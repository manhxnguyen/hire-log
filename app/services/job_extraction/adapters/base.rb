module JobExtraction
  module Adapters
    # Reads jobs from one job board. Subclasses say which URLs are theirs (`match?`) and return a
    # JobData (`call`), or nil when the page should be read like any other. A job that is gone
    # raises SafeFetcher::Error with "not_found".
    class Base
      SOURCE = 'company_site' # these boards publish the company's own openings

      def self.match?(uri) = new(uri).match?

      def self.call(uri) = new(uri).call

      def initialize(uri)
        @uri = uri
      end

      def match? = host?(*self.class::HOSTS) && job.present?

      private

      def host?(*hosts) = @uri.host.to_s.downcase.in?(hosts)

      def get_json(url)
        response = fetch(url, SafeFetcher::JSON)
        data = JSON.parse(response.body) if response
        data if data.is_a?(Hash)
      rescue JSON::ParserError
        nil
      end

      def fetch(url, types)
        response = SafeFetcher.call(url, types:)
        raise SafeFetcher::Error, 'not_found' if response.status.in?([ 404, 410 ])
        raise SafeFetcher::TemporaryError if response.server_error? || response.status == 429

        response if response.success?
      end
    end
  end
end
