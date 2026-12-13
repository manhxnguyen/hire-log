module Auth
  # Finds or creates the user for an OmniAuth callback (spec A7):
  # 1. a known identity signs in its user;
  # 2. otherwise a verified email that matches an existing user links a new identity to it;
  # 3. otherwise a new user is created with a random password (password_set: false).
  # Returns nil when the provider did not give a verified email, or when the matching user is
  # already linked to a different Google account.
  class FromOmniauth
    def self.call(auth) = new(auth).call

    def initialize(auth)
      @auth = auth
    end

    def call
      return if provider.blank? || uid.blank?

      existing_identity&.user || link_or_create
    rescue ActiveRecord::RecordNotUnique
      # Two callbacks raced to create the same identity or user: the other one won.
      existing_identity&.user
    rescue ActiveRecord::RecordInvalid
      nil
    end

    private

    attr_reader :auth

    def link_or_create
      return if email.blank?

      User.transaction do
        user = User.find_by(email_address: email) || create_user!
        user.identities.create!(provider:, uid:)
        user
      end
    end

    def create_user!
      password = SecureRandom.base58(32)
      User.create!(email_address: email, password:, password_confirmation: password, password_set: false)
    end

    def existing_identity
      Identity.includes(:user).find_by(provider:, uid:)
    end

    def provider = auth&.provider.to_s
    def uid = auth&.uid.to_s

    # omniauth-google-oauth2 only fills info.email when Google marks it verified.
    def email
      auth.info&.email if auth.info&.email_verified
    end
  end
end
