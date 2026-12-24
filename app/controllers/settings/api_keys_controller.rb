module Settings
  class ApiKeysController < ApplicationController
    include SettingsSection

    def destroy
      @user.update!(anthropic_api_key: nil, api_key_validated_at: nil)
      redirect_to settings_path, notice: t('.removed'), status: :see_other
    end
  end
end
