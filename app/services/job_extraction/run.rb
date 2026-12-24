module JobExtraction
  # Reads the job behind an application's URL (spec §3.2): from the job board's own data when we
  # know the board, otherwise from the JSON-LD in the page. Fills in the application, or records
  # why that was not possible. The LLM for all other pages comes next (M3/04).
  # Raises SafeFetcher::TemporaryError when it is worth trying again later.
  class Run
    ADAPTERS = [ Adapters::Greenhouse, Adapters::Lever, Adapters::Ashby ].freeze

    def self.call(application) = new(application).call

    def initialize(application)
      @application = application
      @url = application.source_url
      @uri = URI.parse(@url)
    end

    def call
      data = read_board || read_page
      Fill.call(@application, data)
      log("filled status=#{@application.extraction_status}")
    rescue SafeFetcher::TemporaryError
      raise
    rescue SafeFetcher::Error => error
      log("reason=#{error.reason}")
      @application.finish_extraction!('needs_review', error: error.reason)
    end

    private

    def read_board
      @adapter = ADAPTERS.find { it.match?(@uri) }
      @adapter&.call(@uri)
    rescue SafeFetcher::TemporaryError
      raise
    rescue SafeFetcher::Error => error
      raise if error.reason == 'not_found'
    end

    def read_page
      response = SafeFetcher.call(@url, types: SafeFetcher::HTML)
      data = JsonLd.call(response.body) if response.success?
      return data.with(source: source(data)) if data

      reason = UnreadableDetector.call(url: @url, response:, text: HtmlToText.call(response.body))
      raise SafeFetcher::TemporaryError if response.server_error? && !response.headers.key?('cf-mitigated')

      raise SafeFetcher::Error, reason || 'unavailable'
    end

    def source(data)
      host = Company.domain_from(@url)
      return 'linkedin' if ".#{host}".end_with?('.linkedin.com')

      company = Company.domain_from(data.company_website)
      'company_site' if company && ".#{host}".end_with?(".#{company}")
    end

    def log(outcome)
      Rails.logger.info("Job extraction: application=#{@application.id} adapter=#{@adapter&.name&.demodulize || 'Page'} #{outcome}")
    end
  end
end
