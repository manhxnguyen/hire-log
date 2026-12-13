# Handles the return trip from Google. The request phase (POST /auth/google_oauth2) is handled
# by the OmniAuth middleware, which checks the CSRF token through omniauth-rails_csrf_protection.
class OmniauthCallbacksController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: t('sessions.rate_limited') }

  def create
    if (user = Auth::FromOmniauth.call(request.env['omniauth.auth']))
      start_new_session_for user
      redirect_to after_authentication_url, notice: t('.signed_in')
    else
      redirect_to new_session_path, alert: t('.not_linked')
    end
  end

  # OmniAuth redirects here on any error (user cancelled, bad state, CSRF). The provider's
  # message is never echoed back to the page.
  def failure
    redirect_to new_session_path, alert: t('.failed')
  end
end
