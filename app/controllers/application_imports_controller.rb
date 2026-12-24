# "Paste a job URL": the form in the navbar, on the dashboard and on the new application page.
class ApplicationImportsController < ApplicationController
  rate_limit to: 30, within: 1.minute, by: -> { Current.user.id },
             with: -> { redirect_back_or_to root_path, alert: t('application_imports.rate_limited') }

  def create
    result = Applications::CreateFromUrl.call(user: Current.user, url: params[:url])

    case result.outcome
    when :created then redirect_to result.application, notice: t('.created')
    when :duplicate then redirect_to result.application, flash: { warning: t('.duplicate') }
    else redirect_back_or_to root_path, alert: t('.invalid')
    end
  end
end
