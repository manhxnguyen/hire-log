# Be sure to restart your server when you modify this file.

# Strict Content Security Policy (spec §6.1): no inline scripts or styles without a nonce,
# no third-party origins. Add origins here only when a feature needs them.
# See https://guides.rubyonrails.org/security.html#content-security-policy-header
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri :self
    policy.connect_src :self
    policy.font_src :self, :data
    # The "Sign in with Google" form posts to /auth/google_oauth2, which redirects to Google;
    # browsers apply form-action to that redirect too.
    policy.form_action :self, 'https://accounts.google.com'
    policy.frame_ancestors :none
    policy.img_src :self, :data
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self
  end

  # One random nonce per session, so Turbo Drive navigations keep valid nonces.
  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]

  # Add `nonce` to `javascript_tag`, `javascript_include_tag`, and `stylesheet_link_tag` automatically.
  config.content_security_policy_nonce_auto = true
end
