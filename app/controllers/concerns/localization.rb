# Picks the UI language for each request (spec §5):
# session choice → browser Accept-Language → default (:en).
# The user's saved locale takes precedence once Settings exist (M1/05).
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
    locale_from_session || locale_from_accept_language || I18n.default_locale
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
