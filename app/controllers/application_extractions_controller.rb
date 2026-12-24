# "Retry" on an application whose job page could not be read.
class ApplicationExtractionsController < ApplicationController
  before_action :set_application
  rate_limit to: 30, within: 1.minute, by: -> { Current.user.id },
             with: -> { redirect_to @application, alert: t('application_imports.rate_limited') }

  def create
    @application.retry_extraction
    redirect_to @application, status: :see_other
  end

  private

  def set_application
    @application = Current.user.applications.find(params.expect(:application_id))
  end
end
