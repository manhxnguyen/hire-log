# Runs every request in the signed-in user's time zone (spec A11), so "today" and every
# displayed time follow the user. Guests get UTC.
module UserTimeZone
  extend ActiveSupport::Concern

  included do
    around_action :use_user_time_zone
  end

  private

  def use_user_time_zone(&)
    Time.use_zone(authenticated? ? Current.user.time_zone : 'Etc/UTC', &)
  end
end
