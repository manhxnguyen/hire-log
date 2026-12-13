# Settings page (spec §3.7): profile, appearance and Claude API sections.
class SettingsController < ApplicationController
  def show
    @user = Current.user
  end
end
