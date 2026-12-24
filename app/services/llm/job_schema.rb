module Llm
  # The answer Claude must give about a job, and its translation into a JobData. The API enforces
  # the shape; the values are still untrusted, so JobData checks them like any other page data.
  class JobSchema
    TEXT = ->(description) { { type: %w[string null], description: } }
    NUMBER = ->(description) { { type: %w[number null], description: } }
    CHOICE = ->(values, description) { { anyOf: [ { type: 'string', enum: values }, { type: 'null' } ], description: } }

    PROPERTIES = {
      is_job_posting: { type: 'boolean', description: 'true if the text describes one specific job; false for lists of jobs, error pages, sign-in pages and anything else' },
      title: TEXT['Job title only, without company, location or salary'],
      company_name: TEXT['The company that is hiring, not the job board or the recruiter'],
      location_type: CHOICE[Application.location_types.keys, 'Where the work is done; null if not stated'],
      employment_type: CHOICE[Application.employment_types.keys, 'null if not stated or if none of these fits (part-time, internship)'],
      salary_min: NUMBER['Lowest base pay as a plain number, 120000 for "$120k"; null if not stated'],
      salary_max: NUMBER['Highest base pay as a plain number; null if not stated'],
      salary_currency: TEXT['ISO 4217 code such as USD; null if unclear'],
      salary_period: CHOICE[%w[hour day week month year], 'What the pay is for; null if not stated'],
      description: TEXT['The full job description as Markdown, copied word for word. Leave out menus, cookie notices, application forms and links to other jobs']
    }.freeze

    # Only two variants, because the API compiles and caches each one.
    def self.build(description:)
      properties = description ? PROPERTIES : PROPERTIES.except(:description)
      { type: 'object', properties:, required: properties.keys.map(&:to_s), additionalProperties: false }
    end

    # nil when the answer is not what was asked for.
    def self.parse(json)
      answer = JSON.parse(json.to_s)
      return unless answer.is_a?(Hash) && answer['is_job_posting'].in?([ true, false ])
      raise Error, 'unavailable' unless answer['is_job_posting']

      salary = %w[min max currency period].to_h { [ it.to_sym, answer["salary_#{it}"] ] }
      JobExtraction::JobData.build(**answer.symbolize_keys.slice(:title, :company_name, :location_type, :employment_type), salary:)
                            .with(description: markdown(answer['description']))
    rescue JSON::ParserError
      nil
    end

    # Already Markdown, so unlike a page's HTML it only loses its tags.
    def self.markdown(text)
      return unless text.is_a?(String)

      text.gsub(%r{</?[a-z][^<>]*>}i, '').gsub(HtmlToText::INVISIBLE, '').strip.first(Application::DESCRIPTION_MAX_LENGTH).presence
    end
    private_class_method :markdown
  end
end
