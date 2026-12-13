class PasswordsMailer < ApplicationMailer
  # `locale` is passed explicitly because the mail is delivered later by a job,
  # outside the request that knows the user's language.
  def reset(user, locale: I18n.default_locale.to_s)
    @user = user

    I18n.with_locale(locale) do
      mail subject: t('.subject'), to: user.email_address
    end
  end
end
