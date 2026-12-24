module JobExtraction
  module Adapters
    # Ashby job pages. Their public API only returns a company's whole board, which can be larger
    # than SafeFetcher allows, while the page has the same details as JSON-LD. Only the workplace
    # is more exact elsewhere: JSON-LD can't say "hybrid", the page's own data can.
    class Ashby < Base
      HOSTS = %w[jobs.ashbyhq.com].freeze
      JOB_PATH = %r{\A/([^/]+)/(\h{8}-\h{4}-\h{4}-\h{4}-\h{12})}
      WORKPLACE = /"workplaceType":"(\w+)"/

      def call
        page = fetch("https://jobs.ashbyhq.com/#{job.join('/')}", SafeFetcher::HTML)
        data = JsonLd.call(page.body) if page
        return unless data

        workplace = JobData.build(location_type: page.body[WORKPLACE, 1]).location_type
        data.with(source: SOURCE, location_type: workplace || data.location_type)
      end

      private

      def job = @uri.path.match(JOB_PATH)&.captures
    end
  end
end
