# Password reset by email. The response never reveals whether an email is registered.
class PasswordsController < ApplicationController
  layout 'authentication'

  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[edit update]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_password_path, alert: t('passwords.rate_limited') }

  def new
  end

  def create
    if (user = User.find_by(email_address: params[:email_address].to_s.first(User::EMAIL_MAX_LENGTH)))
      PasswordsMailer.reset(user, locale: I18n.locale.to_s).deliver_later
    end

    redirect_to new_session_path, notice: t('.sent')
  end

  def edit
  end

  def update
    if params[:password].blank?
      @user.errors.add(:password, :blank)
      render :edit, status: :unprocessable_content
    elsif @user.update(password_set: true, **params.permit(:password, :password_confirmation))
      Session.where(user: @user).destroy_all
      redirect_to new_session_path, notice: t('.updated')
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user_by_token
    @user = User.find_by_password_reset_token!(params[:token])
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    redirect_to new_password_path, alert: t('passwords.invalid_token')
  end
end
