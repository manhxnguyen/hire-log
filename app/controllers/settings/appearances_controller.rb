module Settings
  # Language and theme. Also called by the navbar theme switcher (JSON) so the choice
  # follows the user to other devices.
  class AppearancesController < ApplicationController
    include SettingsSection

    def update
      updated = @user.update(params.expect(user: %i[locale theme]))
      session[:locale] = @user.locale if updated

      respond_to do |format|
        # Confirm in the language just chosen.
        format.html { updated ? I18n.with_locale(@user.locale || I18n.locale) { saved } : invalid }
        format.json { head(updated ? :no_content : :unprocessable_content) }
      end
    end
  end
end
