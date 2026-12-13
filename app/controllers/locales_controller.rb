# Stores the chosen UI language in the session, and on the user when signed in.
# Unknown values are ignored (allowlist).
class LocalesController < ApplicationController
  allow_unauthenticated_access

  def update
    locale = self.class.available_locale(params[:locale])
    if locale
      session[:locale] = locale.to_s
      Current.user.update!(locale: locale.to_s) if authenticated?
    end

    redirect_back_or_to root_path
  end
end
