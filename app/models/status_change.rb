# One step in an application's status history. Never edited after it is written.
class StatusChange < ApplicationRecord
  # Associations
  belongs_to :application

  # Validations
  validates :from_status, inclusion: { in: ->(_) { Application.statuses.keys } }, allow_nil: true
  validates :to_status, inclusion: { in: ->(_) { Application.statuses.keys } }
  validates :changed_at, presence: true

  # Scopes
  scope :newest_first, -> { order(changed_at: :desc, id: :desc) }

  # Instance methods
  def readonly? = persisted?
end
