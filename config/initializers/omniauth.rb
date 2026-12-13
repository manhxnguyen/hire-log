# Google sign-in (M1/04). Credentials live in Rails credentials:
#   bin/rails credentials:edit --environment development
#   google:
#     client_id: ...
#     client_secret: ...
# OmniAuth 2 only accepts POST on /auth/:provider; omniauth-rails_csrf_protection checks the
# Rails authenticity token there.
google = Rails.application.credentials.google || {}

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, google[:client_id], google[:client_secret],
           scope: 'openid,email,profile',
           prompt: 'select_account',
           # Sign-in only: no refresh token, nothing is called on the user's behalf later.
           access_type: 'online'
end

OmniAuth.config.logger = Rails.logger
# Always redirect errors to /auth/failure (in development OmniAuth would raise instead).
OmniAuth.config.on_failure = ->(env) { OmniAuth::FailureEndpoint.new(env).redirect_to_failure }
