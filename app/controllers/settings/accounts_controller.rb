module Settings
  # Deletes the user's account.
  class AccountsController < ApplicationController
    include SettingsSection

    # The form checks the password, so it must not become a way to guess it.
    rate_limit to: 5, within: 3.minutes, only: :destroy, by: -> { Current.user.id },
               with: -> { redirect_to settings_path, alert: t('settings.rate_limited') }

    def destroy
      confirmation = params.permit(:password, :email_address).to_h.symbolize_keys
      return refused unless Accounts::Destroy.call(user: @user, **confirmation)

      terminate_session
      redirect_to new_session_path, notice: t('.deleted'), status: :see_other
    end

    private

    # Shown next to the form, which is far below the errors of the other sections.
    def refused
      @account_error = @user.errors.full_messages.to_sentence
      @user.errors.clear
      invalid
    end
  end
end
