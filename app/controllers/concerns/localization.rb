# Picks the UI language for each request (spec §5):
# signed-in user's saved locale → session choice → browser Accept-Language → default (:en).
module Localization
  extend ActiveSupport::Concern

  included do
    around_action :switch_locale
  end

  private

  def switch_locale(&action)
    I18n.with_locale(current_locale, &action)
  end

  def current_locale
    locale_from_user || locale_from_session || locale_from_accept_language || I18n.default_locale
  end

  def locale_from_user
    self.class.available_locale(Current.user.locale) if authenticated?
  end

  def locale_from_session
    self.class.available_locale(session[:locale])
  end

  def locale_from_accept_language
    request.accept_language.to_s.split(',').each do |entry|
      locale = self.class.available_locale(entry.split(';').first.to_s.strip.split('-').first)
      return locale if locale
    end
    nil
  end

  class_methods do
    # Returns the matching available locale symbol, or nil for anything else (allowlist).
    def available_locale(value)
      I18n.available_locales.find { |locale| locale.to_s == value.to_s.downcase }
    end
  end
end
