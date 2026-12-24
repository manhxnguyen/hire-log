# Loads what applications/show displays. Shared by the controllers that render that page.
module ApplicationPage
  extend ActiveSupport::Concern

  private

  def load_application_page(application)
    @application = application
    @company = Current.user.companies.find_by(id: application.company_id)
    @status_changes = application.status_changes.newest_first.to_a
    @application_contacts = application.application_contacts.includes(:contact).order(:role, :id).to_a
    @contacts = Current.user.contacts.alphabetical.select(:id, :name).to_a
  end
end
