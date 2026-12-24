module Settings
  class ProfilesController < ApplicationController
    include SettingsSection

    def update
      @user.update(params.expect(user: %i[name time_zone])) ? saved : invalid
    end
  end
end
