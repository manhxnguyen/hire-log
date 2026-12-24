module Settings
  # Claude API key (write-only) and daily extraction limit.
  class AiController < ApplicationController
    include SettingsSection

    rate_limit to: 10, within: 3.minutes, only: :update,
               with: -> { redirect_to settings_path, alert: t('settings.rate_limited') }

    def update
      Settings::UpdateAi.call(@user, params.expect(user: %i[anthropic_api_key llm_daily_limit])) ? saved : invalid
    end
  end
end
