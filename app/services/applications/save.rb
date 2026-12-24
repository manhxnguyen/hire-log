module Applications
  # Saves a create/edit form. The company is typed by name and matched or created, and the
  # fields the user changed are remembered so the extractor leaves them alone (spec A6).
  # An invalid form saves nothing, not even the new company.
  # Filling in a job that could not be read automatically settles its "needs manual import".
  class Save
    def self.call(application, params) = new(application, params).call

    def initialize(application, params)
      @application = application
      @params = params
    end

    def call
      saved = false
      Application.transaction do
        @application.assign_attributes(@params)
        assign_company if @params.key?(:company_name)
        @application.record_user_edits
        settle_extraction
        saved = @application.save
        raise ActiveRecord::Rollback unless saved
      end
      saved
    rescue ActiveRecord::RecordNotUnique # the same URL was saved at the same moment
      @application.errors.add(:source_url, :duplicate_url)
      false
    end

    private

    def settle_extraction
      return unless @application.title.present? && (@application.extraction_needs_review? || @application.extraction_failed?)

      @application.assign_attributes(extraction_status: 'done', extraction_error: nil)
    end

    def assign_company
      company = Companies::FindOrCreate.call(user: @application.user, name: @application.company_name)
      @application.company_id = company&.id
    end
  end
end
