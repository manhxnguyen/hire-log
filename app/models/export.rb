# A file made by ExportJob: the applications of a filtered list (spec §3.6), or everything the
# user has ("full", spec §3.7).
class Export < ApplicationRecord
  include UserOwned

  # Each export is handled on its own, with its one file: nothing to preload.
  self.strict_loading_by_default = false

  KEPT_FOR = 24.hours
  CONTENT_TYPES = { 'csv' => 'text/csv', 'pdf' => 'application/pdf', 'full' => 'application/zip' }.freeze
  LIST_FORMATS = %w[csv pdf].freeze

  # Associations
  has_one_attached :file

  # Enums
  enum :format, CONTENT_TYPES.keys.index_by(&:itself), prefix: true, validate: true
  enum :status, %w[pending processing done failed].index_by(&:itself), default: 'pending', validate: true

  # Callbacks
  # The progress is shown above the user's list and board, or in their settings. These pages
  # refresh themselves.
  after_commit -> { broadcast_refresh_later_to(*(format_full? ? self.class.full_stream(user_id) : Application.list_stream(user_id))) }

  # Scopes
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :available, -> { where(created_at: KEPT_FOR.ago..) }
  scope :expired, -> { where(created_at: ...KEPT_FOR.ago) }

  # Class methods
  def self.full_stream(user_id) = [ "user_#{user_id}", :full_exports ]

  # Instance methods
  def in_progress? = pending? || processing?

  def filename
    name, extension = format_full? ? %w[data zip] : [ 'applications', format ]
    "hirelog-#{name}-#{created_at.to_date.iso8601}.#{extension}"
  end

  # Adds the finished file. Returns false when the export was deleted meanwhile; its file is then
  # deleted too, instead of staying behind.
  def finish!(content, row_count:)
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(content), filename:, content_type: CONTENT_TYPES.fetch(format), identify: false)
    with_lock do
      file.attach(blob)
      update!(status: 'done', row_count:)
    end
    true
  rescue ActiveRecord::RecordNotFound
    blob.purge
    false
  end

  # Deletes the export with its file, also when the job is just adding one.
  def remove!
    with_lock { destroy! }
  rescue ActiveRecord::RecordNotFound
    nil # already deleted
  end
end
