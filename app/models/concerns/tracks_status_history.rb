# Keeps the status history and the dates that follow from it:
# - a StatusChange on create and on every status change;
# - applied_at = today (in the user's time zone) when moving to "applied" without a date;
# - last_activity_at on every create or change, except the progress of reading the job page.
module TracksStatusHistory
  extend ActiveSupport::Concern

  BACKGROUND_FIELDS = %w[extraction_status extraction_error].freeze

  included do
    has_many :status_changes, dependent: :delete_all

    before_save :fill_applied_at, if: :will_save_change_to_status?
    before_save :record_activity, if: -> { new_record? || (changed - BACKGROUND_FIELDS).any? }
    after_save :record_status_change, if: -> { previously_new_record? || saved_change_to_status? }
  end

  private

  def fill_applied_at
    self.applied_at ||= Date.current if applied?
  end

  def record_activity
    self.last_activity_at = Time.current
  end

  def record_status_change
    from = status_before_last_save unless previously_new_record?
    status_changes.create!(from_status: from, to_status: status, changed_at: last_activity_at)
  end
end
