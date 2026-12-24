# One request to Claude, made with the user's own key (spec §5.2). Never holds the key, the page
# or the answer.
class LlmUsage < ApplicationRecord
  include UserOwned

  # Associations
  belongs_to :application, optional: true

  # Validations
  validates :model, presence: true
  validates :input_tokens, :output_tokens, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # Scopes

  # Requests that failed before Claude read anything cost nothing and don't use up the limit.
  scope :counted, -> { where('success IS NOT FALSE OR input_tokens > 0') }
  scope :today_for, ->(user) { for_user(user).where(created_at: Time.current.in_time_zone(user.time_zone).beginning_of_day..) }
end
