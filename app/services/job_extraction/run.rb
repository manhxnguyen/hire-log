module JobExtraction
  # Reads the job page of an application and records the outcome. For now a readable page still
  # needs a manual import: the adapters and the LLM that fill in the fields come next (M3/03, M3/04).
  # Raises SafeFetcher::TemporaryError when it is worth trying again later.
  class Run
    def self.call(application) = new(application).call

    def initialize(application)
      @application = application
    end

    def call
      reason = read_page
      Rails.logger.info("Job extraction: application=#{@application.id} reason=#{reason}")
      @application.finish_extraction!('needs_review', error: reason)
    end

    private

    def read_page
      url = @application.source_url
      response = SafeFetcher.call(url, types: SafeFetcher::HTML)
      reason = UnreadableDetector.call(url:, response:, text: HtmlToText.call(response.body))
      raise SafeFetcher::TemporaryError if response.server_error? && !response.headers.key?('cf-mitigated')

      reason || 'unavailable'
    rescue SafeFetcher::TemporaryError
      raise
    rescue SafeFetcher::Error => error
      error.reason
    end
  end
end
