# "Paste job description" on the application page, for jobs Hirelog can't read by itself.
class ApplicationPastedDescriptionsController < ApplicationController
  include ApplicationPage

  before_action :set_application
  rate_limit to: 30, within: 1.minute, by: -> { Current.user.id },
             with: -> { redirect_to application_path(params[:application_id].to_i), alert: t('application_imports.rate_limited') }

  def create
    if Applications::PasteDescription.call(@application, params[:text])
      redirect_to @application, notice: t('.created'), status: :see_other
    else
      @pasted_text = @application.description
      @paste_errors = @application.errors.dup
      load_application_page(Current.user.applications.find(@application.id)) # as saved, without the rejected text
      render 'applications/show', status: :unprocessable_content
    end
  end

  private

  def set_application
    @application = Current.user.applications.find(params.expect(:application_id))
  end
end
