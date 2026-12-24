module Applications
  # Saves a create/edit form. The company is typed by name and matched or created, and the
  # fields the user changed are remembered so the extractor leaves them alone (spec A6).
  # An invalid form saves nothing, not even the new company.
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
        saved = @application.save
        raise ActiveRecord::Rollback unless saved
      end
      saved
    end

    private

    def assign_company
      company = Companies::FindOrCreate.call(user: @application.user, name: @application.company_name)
      @application.company_id = company&.id
    end
  end
end
