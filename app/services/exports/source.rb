module Exports
  # What an export contains: the applications of the saved filter, in the order of the list.
  class Source
    BATCH_SIZE = 200
    # The job descriptions are left out: they are long, and spreadsheet cells can't hold them.
    FIELDS = (Application.column_names - %w[description user_edited_fields]).freeze

    def initialize(export)
      @user = User.find(export.user_id)
      @filter = Applications::Filter.from_params(@user, ActionController::Parameters.new(export.filters))
    end

    attr_reader :user

    def count = ids.size

    # Loads a few at a time, so a long list does not fill the memory.
    def each(preload: [])
      return enum_for(:each, preload:) unless block_given?

      ids.each_slice(BATCH_SIZE) do |slice|
        batch = @user.applications.where(id: slice).select(*FIELDS).includes(preload).index_by(&:id)
        slice.each { |id| yield batch[id] if batch[id] } # one may have been deleted meanwhile
      end
    end

    # The filters as [label, value] pairs, for the top of a document.
    def summary
      [ [ I18n.t('exports.pdf.search'), @filter.q ], [ Application.human_attribute_name(:status), statuses ],
        [ Application.human_attribute_name(:company), company ], *enums, [ I18n.t('exports.pdf.period'), period ] ].select(&:last)
    end

    private

    def ids = @ids ||= @filter.results.ids

    def helpers = ApplicationController.helpers

    def statuses = @filter.status.map { helpers.enum_label(Application, :status, it) }.join(', ').presence

    def company = @filter.companies.find { |_, id| id.to_s == @filter.company_id }&.first

    def enums
      { location_type: @filter.location_type, employment_type: @filter.employment_type, source: @filter.source,
        extraction_status: @filter.extraction }.map { |name, value| [ Application.human_attribute_name(name), helpers.enum_label(Application, name, value) ] }
    end

    def period
      range = @filter.custom_range? ? [ @filter.from, @filter.to ].map { it ? I18n.l(it.to_date) : '…' }.join(' – ') : helpers.enum_label(Applications::Filter, :range, @filter.range)
      "#{range} (#{helpers.enum_label(Applications::Filter, :date_basis, @filter.date_basis)})"
    end
  end
end
