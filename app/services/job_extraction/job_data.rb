module JobExtraction
  # What was read about a job, cleaned up and limited to values an application accepts. Everything
  # comes from other people's pages, so anything odd becomes nil instead of an error.
  JobData = Data.define(:title, :company_name, :company_website, :description, :location_type, :employment_type,
                        :source, :salary_min, :salary_max, :salary_currency, :salary_period) do
    # The first match wins, so "Contract to hire" is not a contract.
    const_set :EMPLOYMENT_TYPES, { /(contract|temp)[\s_-]*to[\s_-]*(hire|perm)/i => 'contract_to_hire', /contract/i => 'contract',
                                   /full[\s_-]*time/i => 'full_time' }.freeze
    const_set :LOCATION_TYPES, { /hybrid/i => 'hybrid', /remote|telecommute/i => 'remote', /on[\s_-]*site|in[\s_-]*(office|person)/i => 'onsite' }.freeze
    const_set :SALARY_PERIODS, { /hour/i => 'hour', /month/i => 'month', /year|annual|annum/i => 'year' }.freeze
    # Profiles and job boards are not the company's own website; using them would match every
    # company to the same one.
    const_set :SHARED_HOSTS, %w[
      linkedin.com facebook.com x.com twitter.com instagram.com youtube.com glassdoor.com indeed.com
      crunchbase.com wikipedia.org greenhouse.io lever.co ashbyhq.com google.com
    ].freeze

    class << self
      # `description` is HTML; the types and the period are the site's own words.
      # `salary`: { min:, max:, currency:, period: }.
      def build(title: nil, company_name: nil, company_website: nil, description: nil, location_type: nil,
                employment_type: nil, source: nil, salary: {})
        new(title: text(title, Application::TITLE_MAX_LENGTH), company_name: text(company_name, Company::NAME_MAX_LENGTH),
            company_website: website(company_website), source:,
            description: (HtmlToMarkdown.call(description)&.first(Application::DESCRIPTION_MAX_LENGTH) if description.is_a?(String)),
            location_type: match(self::LOCATION_TYPES, location_type), employment_type: match(self::EMPLOYMENT_TYPES, employment_type),
            **salary_fields(**{ min: nil, max: nil, currency: nil, period: nil }, **salary))
      end

      private

      def text(value, limit)
        CGI.unescapeHTML(value).gsub(HtmlToText::INVISIBLE, ' ').squish.first(limit).presence if value.is_a?(String)
      end

      # `value` may be a list; the first one we know is used.
      def match(table, value)
        Array(value).grep(String).each { |word| table.each { |pattern, result| return result if word.match?(pattern) } }
        nil
      end

      def website(value)
        url = Array(value).grep(String).find { SafeUrlValidator.safe?(it) }
        url unless url.nil? || self::SHARED_HOSTS.any? { |host| ".#{URI.parse(url).host.downcase}".end_with?(".#{host}") }
      end

      def salary_fields(min:, max:, currency:, period:)
        known_period = match(self::SALARY_PERIODS, period)
        amounts = [ amount(min), amount(max) ].compact
        # An amount per day or week would be shown as something it is not.
        amounts = [] if period.present? && known_period.nil?
        currency = currency.to_s.upcase[/\A[A-Z]{3}\z/]
        return { salary_min: nil, salary_max: nil, salary_currency: nil, salary_period: nil } if amounts.empty?

        { salary_min: (amounts.min if amount(min)), salary_max: (amounts.max if amount(max)), salary_currency: currency, salary_period: known_period }
      end

      def amount(value)
        number = BigDecimal(value.to_s.delete(', '), exception: false)
        number if number&.finite? && number.positive? && Application::SALARY_RANGE.cover?(number)
      end
    end

    def complete? = [ title, company_name, description ].all?

    def salary? = [ salary_min, salary_max ].any?

    # Whether reading the text could still add something.
    def gaps? = !complete? || !salary? || location_type.nil? || employment_type.nil?

    # What is known stays; the salary is taken as a whole.
    def fill_gaps(other)
      other = other.with(salary_min: nil, salary_max: nil, salary_currency: nil, salary_period: nil) if salary?
      with(**other.to_h.select { |field, _| public_send(field).nil? })
    end
  end
end
