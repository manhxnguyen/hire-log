# Stores the chosen UI language in the session. Unknown values are ignored (allowlist).
class LocalesController < ApplicationController
  allow_unauthenticated_access

  def update
    locale = self.class.available_locale(params[:locale])
    session[:locale] = locale.to_s if locale

    redirect_back_or_to root_path
  end
end
