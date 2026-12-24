# HR people and referrers of an application. The section on the application page is a Turbo
# Frame, so adding or removing one only refreshes that section.
class ApplicationContactsController < ApplicationController
  include ApplicationPage

  before_action :set_application

  def create
    link = Applications::LinkContact.call(user: Current.user, application: @application, **link_params)

    if link.persisted?
      redirect_to @application, status: :see_other
    else
      load_application_page(@application)
      @link_errors = link.errors
      render 'applications/show', status: :unprocessable_content
    end
  end

  # Only removes the link; the contact itself is kept.
  def destroy
    @application.application_contacts.find(params.expect(:id)).destroy!
    @application.touch(:last_activity_at)
    redirect_to @application, status: :see_other
  end

  private

  def set_application
    @application = Current.user.applications.find(params.expect(:application_id))
  end

  def link_params
    params.expect(application_contact: %i[role contact_id name]).to_h.symbolize_keys.with_defaults(role: nil)
  end
end
