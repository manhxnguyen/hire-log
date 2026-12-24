module JobExtraction
  module Adapters
    # Greenhouse Job Board API: https://docs.greenhouse.io/job-board.html
    class Greenhouse < Base
      HOSTS = %w[boards.greenhouse.io job-boards.greenhouse.io boards.eu.greenhouse.io job-boards.eu.greenhouse.io].freeze
      JOB_PATH = %r{\A/([\w-]+)/jobs/(\d+)}
      EMBED_PATH = '/embed/job_app'.freeze
      # Companies name this custom field themselves.
      LOCATION_FIELD = /location type|workplace|work (type|model|arrangement|mode)/i

      def call
        board, id = job
        data = get_json("https://boards-api.greenhouse.io/v1/boards/#{board}/jobs/#{id}?pay_transparency=true")
        return unless data&.key?('title')

        JobData.build(title: data['title'], company_name: data['company_name'], description: CGI.unescapeHTML(data['content'].to_s),
                      location_type: location_type(data), salary: salary(data['pay_input_ranges']), source: SOURCE)
      end

      private

      def job
        return @uri.path.match(JOB_PATH)&.captures unless @uri.path == EMBED_PATH

        query = Rack::Utils.parse_query(@uri.query)
        board, id = query.values_at('for', 'token')
        [ board, id ] if board.to_s.match?(/\A[\w-]+\z/) && id.to_s.match?(/\A\d+\z/)
      end

      def location_type(data)
        field = Array(data['metadata']).grep(Hash).find { it['name'].to_s.match?(LOCATION_FIELD) && it['value'].present? }
        return field['value'] if field

        # "Remote - US" is a remote job; "Remote-Friendly | Seattle" says little.
        name = data['location']['name'].to_s if data['location'].is_a?(Hash)
        'remote' if name&.match?(/\Aremote\b(?!-friendly)/i)
      end

      # One range per place. They are joined when they share a currency; the API does not name the
      # period, only sometimes the title does ("Annual Salary").
      def salary(ranges)
        ranges = Array(ranges).grep(Hash)
        return {} if ranges.empty? || ranges.map { it['currency_type'] }.uniq.many?

        periods = ranges.map { it['title'].to_s[/hour|month|annual|year/i]&.downcase }.uniq
        return {} if periods.many?

        { min: dollars(ranges.map { it['min_cents'] }.grep(Integer).min), max: dollars(ranges.map { it['max_cents'] }.grep(Integer).max),
          currency: ranges.first['currency_type'], period: periods.first }
      end

      def dollars(cents) = (cents.to_d / 100 if cents)
    end
  end
end
