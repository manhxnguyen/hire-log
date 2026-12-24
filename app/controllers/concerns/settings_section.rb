# Shared behaviour for the controllers behind each Settings section: they always work on
# Current.user (never a user id from params) and re-render the Settings page on errors.
module SettingsSection
  extend ActiveSupport::Concern

  included do
    before_action { @user = Current.user }
  end

  private

  def saved
    redirect_to settings_path, notice: t('settings.saved'), status: :see_other
  end

  def invalid
    render 'settings/show', status: :unprocessable_content
  end
end
