module Exports
  # One row per application. Starts with a byte order mark, without which Excel misreads accents.
  class Csv
    BOM = "\uFEFF"
    # Spreadsheets run cells that start like this as formulas (CSV injection, spec §6.1).
    FORMULA = /\A\s*[=+\-@]|\A[\t\r\n]/
    COLUMNS = %i[title company status location_type employment_type source applied_at salary_min salary_max salary_currency salary_period
                 asked_referral reached_out source_url official_url linkedin_url last_activity_at created_at notes].freeze

    # Returns the text of the file. `source`: an Exports::Source.
    def self.call(source) = new(source).call

    def self.safe(value)
      value.is_a?(String) && value.match?(FORMULA) ? "'#{value}" : value
    end

    def initialize(source)
      @source = source
    end

    def call
      ::CSV.generate(+BOM) do |csv|
        csv << COLUMNS.map { Application.human_attribute_name(it) }
        @source.each(preload: :company) { |application| csv << COLUMNS.map { self.class.safe(cell(application, it)) } }
      end
    end

    private

    def cell(application, column)
      value = application.public_send(column)
      case column
      when :title then helpers.application_title(application)
      when :company then value&.name
      when :status, :location_type, :employment_type, :source, :salary_period then helpers.enum_label(Application, column, value)
      when :salary_min, :salary_max then value && (value.frac.zero? ? value.to_i : value.to_s('F'))
      else format(value)
      end
    end

    def format(value)
      case value
      when true, false then I18n.t(value ? 'shared.yes' : 'shared.no')
      when Time then value.in_time_zone.strftime('%Y-%m-%d %H:%M')
      when Date then value.iso8601
      else value
      end
    end

    def helpers = ApplicationController.helpers
  end
end
