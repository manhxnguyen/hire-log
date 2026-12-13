# A sign-in method from an external provider (Google) linked to a user.
class Identity < ApplicationRecord
  PROVIDERS = %w[google_oauth2].freeze

  # Associations
  belongs_to :user

  # Validations
  validates :provider, inclusion: { in: PROVIDERS }
  validates :uid, presence: true, length: { maximum: 255 }, uniqueness: { scope: :provider }
  validates :provider, uniqueness: { scope: :user_id }
end
