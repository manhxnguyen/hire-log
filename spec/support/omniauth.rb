# Never call Google in tests: OmniAuth returns OmniAuth.config.mock_auth instead.
OmniAuth.config.test_mode = true

module OmniauthHelpers
  def mock_google_auth(uid: '109876543210', email: 'jane@gmail.com', email_verified: true)
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: 'google_oauth2',
      uid:,
      # omniauth-google-oauth2 leaves info.email empty when Google has not verified it.
      info: { email: (email if email_verified), unverified_email: email, email_verified:, name: 'Jane Doe' }
    )
  end

  def mock_google_failure(reason = :invalid_credentials)
    OmniAuth.config.mock_auth[:google_oauth2] = reason
  end
end

RSpec.configure do |config|
  config.include OmniauthHelpers, type: :request
  config.include OmniauthHelpers, type: :system
  config.include OmniauthHelpers, type: :service
  config.after { OmniAuth.config.mock_auth.delete(:google_oauth2) }
end
