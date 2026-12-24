# A file with the applications of a filtered list (spec §3.6), made by ExportJob.
class Export < ApplicationRecord
  include UserOwned

  # Each export is handled on its own, with its one file: nothing to preload.
  self.strict_loading_by_default = false

  KEPT_FOR = 24.hours
  CONTENT_TYPES = { 'csv' => 'text/csv', 'pdf' => 'application/pdf' }.freeze

  # Associations
  has_one_attached :file

  # Enums
  enum :format, CONTENT_TYPES.keys.index_by(&:itself), prefix: true, validate: true
  enum :status, %w[pending processing done failed].index_by(&:itself), default: 'pending', validate: true

  # Callbacks
  # The progress is shown above the user's list and board, which refresh themselves.
  after_commit -> { broadcast_refresh_later_to(*Application.list_stream(user_id)) }

  # Scopes
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :available, -> { where(created_at: KEPT_FOR.ago..) }
  scope :expired, -> { where(created_at: ...KEPT_FOR.ago) }

  # Instance methods
  def in_progress? = pending? || processing?

  def filename = "hirelog-applications-#{created_at.to_date.iso8601}.#{format}"
end
