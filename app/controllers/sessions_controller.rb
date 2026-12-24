class SessionsController < ApplicationController
  layout 'authentication'

  allow_unauthenticated_access only: %i[new create]
  before_action :redirect_authenticated_user, only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: t('sessions.rate_limited') }

  def new
  end

  def create
    if (user = User.authenticate_by(email_address: params[:email_address].to_s, password: params[:password].to_s))
      start_new_session_for user
      redirect_to after_authentication_url, notice: t('.signed_in')
    else
      flash.now[:alert] = t('.invalid')
      @email_address = params[:email_address].to_s.first(User::EMAIL_MAX_LENGTH)
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, notice: t('.signed_out'), status: :see_other
  end
end
