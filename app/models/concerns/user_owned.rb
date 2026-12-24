# Records that belong to one user (spec A9). Controllers reach them only through
# Current.user (e.g. Current.user.companies), never by a user id from params.
module UserOwned
  extend ActiveSupport::Concern

  included do
    belongs_to :user

    scope :for_user, ->(user) { where(user:) }
  end
end
