module Accounts
  # Closes an account for good. Nobody can sign in to it from this moment, and its email address
  # is free again; AccountDestroyJob then deletes the data in the background.
  class Destroy
    def self.call(...) = new(...).call

    # `password`: for users who have one. `email_address`: typed by users who only use Google.
    def initialize(user:, password: nil, email_address: nil)
      @user = user
      @password = password.to_s
      @email_address = email_address.to_s
    end

    # Returns whether the account was closed, with the reason in `user.errors`.
    def call
      return refuse unless confirmed?

      User.transaction do
        close
        AccountDestroyJob.perform_later(@user.id) # last: if it can't be queued, nothing has changed
      end
      ActionCable.server.remote_connections.where(current_user: @user).disconnect
      true
    end

    private

    def confirmed?
      return @user.authenticate(@password).present? if @user.password_set?

      User.normalize_value_for(:email_address, @email_address) == @user.email_address
    end

    def refuse
      @user.errors.add(:base, @user.password_set? ? :wrong_password : :wrong_email)
      false
    end

    # The new password also ends any password reset link. Unsaved changes of the caller's record
    # are not wanted here, so this uses its own.
    def close
      password = SecureRandom.base58(32)
      User.find(@user.id).update!(email_address: "#{SecureRandom.uuid}@deleted.invalid", password:, name: nil,
                                  anthropic_api_key: nil, api_key_validated_at: nil)
      Session.where(user_id: @user.id).delete_all
      Identity.where(user_id: @user.id).delete_all
    end
  end
end
