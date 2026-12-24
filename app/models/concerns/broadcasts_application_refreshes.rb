# Tells open pages to refresh themselves when an application changes (Turbo morphing): the user's
# applications list, and the application's own page.
module BroadcastsApplicationRefreshes
  extend ActiveSupport::Concern

  included do
    after_commit -> { broadcast_refresh_later_to(*self.class.list_stream(user_id)) }
    after_update_commit -> { broadcast_refresh_later } # not on delete: the page would be gone
  end

  class_methods do
    # Stream for one user's list. Pages subscribe with a signed name, so it can't be guessed.
    def list_stream(user_id) = [ "user_#{user_id}", :applications ]
  end
end
