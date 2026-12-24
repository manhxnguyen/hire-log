module JobExtraction
  # Writes what was read into the application. Fields the user has edited stay as they are
  # (spec A6), also when the edit happened while the page was being read.
  class Fill
    # Problems the user has to solve before a retry can work.
    FAILURES = %w[invalid_api_key ai_billing ai_failed].freeze
    SALARY_FIELDS = %w[salary_min salary_max salary_currency salary_period].freeze

    # `problem`: why the job could not be read in full (TracksExtraction::EXTRACTION_ERRORS), if so.
    def self.call(...) = new(...).call

    def initialize(application, data, problem: nil)
      @application = application
      @data = data
      @problem = problem
    end

    def call
      @application.with_lock do
        @application.assign_attributes(attributes)
        drop_invalid_values
        finish
      end
    end

    private

    # With the main details known, it does not matter that Claude could not add to them.
    def finish
      complete = @application.title && @application.company_id && @application.description
      return @application.finish_extraction!('done') if complete && @problem != 'suspicious'

      @application.finish_extraction!(FAILURES.include?(@problem) ? 'failed' : 'needs_review', error: @problem || 'incomplete')
    end

    def attributes
      edited = @application.user_edited_fields
      values = @data.to_h.stringify_keys.slice(*Application::EXTRACTABLE_FIELDS).compact.except(*edited)
      # A salary only makes sense as a whole: all four fields, or none of them.
      if edited.intersect?(SALARY_FIELDS) then values = values.except(*SALARY_FIELDS)
      elsif @data.salary_min || @data.salary_max then values.merge!(@data.to_h.stringify_keys.slice(*SALARY_FIELDS))
      end
      values['company_id'] = company&.id || @application.company_id unless edited.include?('company_id')
      values
    end

    def company
      Companies::FindOrCreate.call(user: User.find(@application.user_id), name: @data.company_name, website: @data.company_website)
    end

    # One value we did not expect must not cost the user all the others.
    def drop_invalid_values
      return if @application.valid?

      @application.restore_attributes(@application.errors.attribute_names.map(&:to_s) & @application.changed)
    end
  end
end
