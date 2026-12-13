# Cookie-based authentication (Rails 8 generator), hardened for spec §6.1:
# the Rails session is reset on sign-in and sign-out (session fixation), and the
# session cookie is HttpOnly, SameSite=Lax and Secure in production.
module Authentication
  extend ActiveSupport::Concern

  # Session keys that survive a session reset (UI choices, not identity).
  PRESERVED_SESSION_KEYS = %w[locale].freeze

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  def authenticated?
    resume_session
  end

  def require_authentication
    resume_session || request_authentication
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  def find_session_by_cookie
    Session.strict_loading(false).find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
  end

  def request_authentication
    session[:return_to_after_authenticating] = request.url if request.get? || request.head?
    redirect_to new_session_path
  end

  def after_authentication_url
    session.delete(:return_to_after_authenticating) || root_url
  end

  def redirect_authenticated_user
    redirect_to root_path if authenticated?
  end

  def start_new_session_for(user)
    reset_session_keeping(PRESERVED_SESSION_KEYS + %w[return_to_after_authenticating])

    user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
      Current.session = session
      cookies.signed.permanent[:session_id] = {
        value: session.id, httponly: true, same_site: :lax, secure: Rails.env.production?
      }
    end
  end

  def terminate_session
    Current.session&.destroy
    cookies.delete(:session_id)
    reset_session_keeping(PRESERVED_SESSION_KEYS)
  end

  def reset_session_keeping(keys)
    kept = keys.index_with { |key| session[key] }.compact
    reset_session
    kept.each { |key, value| session[key] = value }
  end
end
