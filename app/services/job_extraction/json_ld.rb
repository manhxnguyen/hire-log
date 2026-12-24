module JobExtraction
  # Reads the schema.org JobPosting that many career sites embed for search engines.
  # Returns a JobData, or nil when the page has none, or several (a list of jobs).
  class JsonLd
    def self.call(html) = new(html).call

    def initialize(html)
      @html = html
    end

    def call
      postings = blocks.flat_map { find_postings(it) }.uniq
      build(postings.first) if postings.one?
    end

    private

    def blocks
      Nokogiri::HTML5.parse(@html).css('script[type="application/ld+json"]').filter_map do |script|
        JSON.parse(script.text.gsub(/[[:cntrl:]]/, ' ')) # raw line breaks inside strings are common
      rescue JSON::ParserError
        nil
      end
    rescue ArgumentError
      [] # nested or attributed far beyond any real page
    end

    def find_postings(node)
      case node
      when Array then node.flat_map { find_postings(it) }
      when Hash then Array(node['@type']).include?('JobPosting') ? [ node ] : find_postings(node['@graph'])
      else []
      end
    end

    def build(posting)
      company = posting['hiringOrganization']
      company = { 'name' => company } unless company.is_a?(Hash)
      JobData.build(title: posting['title'], company_name: company['name'], company_website: company['sameAs'] || company['url'],
                    description: posting['description'], location_type: posting['jobLocationType'],
                    employment_type: posting['employmentType'], salary: salary(posting['baseSalary']))
    end

    # { currency:, value: { minValue:, maxValue:, value:, unitText: } }, where `value` may also be a number.
    def salary(base)
      return {} unless base.is_a?(Hash)

      value = base['value'].is_a?(Hash) ? base['value'] : { 'value' => base['value'] }
      { min: value['minValue'] || value['value'], max: value['maxValue'], currency: base['currency'] || value['currency'],
        period: value['unitText'] || base['unitText'] }
    end
  end
end
