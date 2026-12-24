module JobExtraction
  module Adapters
    # Lever Postings API: https://github.com/lever/postings-api
    class Lever < Base
      HOSTS = %w[jobs.lever.co jobs.eu.lever.co].freeze
      JOB_PATH = %r{\A/([\w.-]+)/(\h{8}-\h{4}-\h{4}-\h{4}-\h{12})}

      def call
        site, id = job
        data = get_json("https://#{@uri.host.downcase.sub('jobs.', 'api.')}/v0/postings/#{site}/#{id}")
        return unless data&.key?('text')

        categories = data['categories'].is_a?(Hash) ? data['categories'] : {}
        JobData.build(title: data['text'], company_name: company_name(site, id), description: description(data),
                      location_type: data['workplaceType'], employment_type: categories['commitment'],
                      salary: salary(data['salaryRange']), source: SOURCE)
      end

      private

      def job = @uri.path.match(JOB_PATH)&.captures

      # The API leaves the company's name out; the job page has it.
      def company_name(site, id)
        page = fetch("https://#{@uri.host}/#{site}/#{id}", SafeFetcher::HTML)
        (page && JsonLd.call(page.body)&.company_name) || site.titleize
      rescue SafeFetcher::Error
        site.titleize
      end

      def description(data)
        lists = Array(data['lists']).grep(Hash).map { "<h3>#{it['text']}</h3><ul>#{it['content']}</ul>" }
        [ data['description'], *lists, data['additional'] ].grep(String).join("\n")
      end

      # The interval looks like "per-year-salary" or "per-hour-wage".
      def salary(range)
        return {} unless range.is_a?(Hash)

        { min: range['min'], max: range['max'], currency: range['currency'], period: range['interval'] }
      end
    end
  end
end
