module JobExtraction
  # Reads the job behind an application's URL (spec §3.2): from the job board's own data when we
  # know the board, otherwise from the page. Claude fills in what these leave open, when the user
  # has a key and is within their daily limit. Fills in the application, or records why that was
  # not possible.
  # Raises SafeFetcher::TemporaryError or Llm::TemporaryError when it is worth trying again later.
  class Run
    ADAPTERS = [ Adapters::Greenhouse, Adapters::Lever, Adapters::Ashby ].freeze

    def self.call(application) = new(application).call

    def initialize(application)
      @application = application
      @url = application.source_url
      @uri = URI.parse(@url)
    end

    def call
      read_board || read_page
      problem = ask_claude if @data.nil? || @data.gaps?
      Fill.call(@application, @data || JobData.build(source: source), problem:)
      log("status=#{@application.extraction_status} reason=#{@application.extraction_error}")
    rescue SafeFetcher::TemporaryError
      raise
    rescue SafeFetcher::Error => error
      log("reason=#{error.reason}")
      @application.finish_extraction!('needs_review', error: error.reason)
    end

    private

    def read_board
      @adapter = ADAPTERS.find { it.match?(@uri) }
      @data = @adapter&.call(@uri)
      @text = @data&.description
      @data
    rescue SafeFetcher::TemporaryError
      raise
    rescue SafeFetcher::Error => error
      raise if error.reason == 'not_found'
    end

    def read_page
      response = SafeFetcher.call(@url, types: SafeFetcher::HTML)
      @data = JsonLd.call(response.body) if response.success?
      @text = HtmlToText.call(response.body)
      check_readable(response) unless @data
      return unless @data

      @data = @data.with(source:)
      # Without JavaScript, the page itself may be nearly empty.
      @text = @data.description if @data.description.to_s.length > @text.length
    end

    def check_readable(response)
      reason = UnreadableDetector.call(url: @url, response:, text: @text)
      raise SafeFetcher::TemporaryError if response.server_error? && !response.headers.key?('cf-mitigated')
      raise SafeFetcher::Error, reason if reason
    end

    # Adds what Claude finds to @data. Returns the reason when the user should know about a problem.
    def ask_claude
      return if @text.blank?

      answer = Llm::JobExtractor.call(application: @application, text: @text, known: @data)
      @data = @data ? @data.fill_gaps(answer) : answer.with(source:)
      'suspicious' if Llm::InjectionDetector.call(@text)
    rescue Llm::TemporaryError => error
      raise unless @data&.complete? # otherwise good enough without Claude

      error.reason
    rescue Llm::Error => error
      error.reason
    end

    def source
      host = Company.domain_from(@url)
      return 'linkedin' if ".#{host}".end_with?('.linkedin.com')

      company = Company.domain_from(@data&.company_website)
      'company_site' if company && ".#{host}".end_with?(".#{company}")
    end

    def log(outcome)
      Rails.logger.info("Job extraction: application=#{@application.id} adapter=#{@adapter&.name&.demodulize || 'Page'} #{outcome}")
    end
  end
end
