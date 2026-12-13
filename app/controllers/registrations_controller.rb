# Sign up with email + password. Signs the new user in right away.
class RegistrationsController < ApplicationController
  layout 'authentication'

  allow_unauthenticated_access
  before_action :redirect_authenticated_user
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_registration_path, alert: t('registrations.rate_limited') }

  def new
    @user = User.new
  end

  def create
    @user = User.new(registration_params)
    @user.assign_attributes(detected_preferences)

    if @user.save
      start_new_session_for @user
      redirect_to root_path, notice: t('.welcome')
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # The browser's time zone (hidden field) and the language picked before signing up.
  # Anything unexpected is dropped, so it never blocks the sign-up.
  def detected_preferences
    { time_zone: User.canonical_time_zone(params[:time_zone]), locale: session[:locale] }.compact
  end

  def registration_params
    params.expect(user: %i[email_address password password_confirmation])
  end
end
