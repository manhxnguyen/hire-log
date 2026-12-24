# A job the user is interested in or has applied to (spec §4).
class Application < ApplicationRecord
  include UserOwned
  include TracksStatusHistory
  include TracksExtraction
  include BroadcastsApplicationRefreshes
  include Searchable

  TITLE_MAX_LENGTH = 300
  DESCRIPTION_MAX_LENGTH = 100_000
  NOTES_MAX_LENGTH = 20_000
  SALARY_RANGE = (0..9_999_999_999)
  # Fields the extractor may fill (M3). Once the user edits one, it is theirs (spec A6).
  EXTRACTABLE_FIELDS = %w[
    title company_id linkedin_url official_url description location_type employment_type source
    salary_min salary_max salary_currency salary_period
  ].freeze
  MULTILINE = ->(text) { text.gsub(/\r\n?/, "\n").strip.presence } # browsers submit CRLF

  # Company name typed in the form; Applications::Save turns it into a company.
  attr_accessor :company_name

  # Associations
  belongs_to :company, optional: true
  has_many :application_contacts, dependent: :delete_all
  has_many :interview_rounds, dependent: :delete_all # their interviewer links cascade in the database

  # Enums
  enum :status, %w[wishlist applied screening interviewing offer accepted rejected withdrawn ghosted].index_by(&:itself),
       default: 'wishlist', validate: true
  enum :location_type, %w[remote hybrid onsite].index_by(&:itself), prefix: true, validate: { allow_nil: true }
  enum :employment_type, %w[full_time contract contract_to_hire].index_by(&:itself), prefix: true, validate: { allow_nil: true }
  enum :source, %w[linkedin company_site referral job_board other].index_by(&:itself), prefix: true, validate: { allow_nil: true }
  enum :salary_period, %w[hour month year].index_by(&:itself), prefix: true, validate: { allow_nil: true }

  # Normalizations
  normalizes :title, with: ->(title) { title.squish.presence }
  normalizes :source_url, :linkedin_url, :official_url, with: ->(url) { SafeUrlValidator.with_default_scheme(url) }
  normalizes :description, :notes, with: MULTILINE
  normalizes :salary_currency, with: ->(currency) { currency.strip.upcase.presence }

  # Validations
  validates :title, presence: true, unless: :extraction_status? # unknown until the job page is read
  validates :title, length: { maximum: TITLE_MAX_LENGTH }
  validates :source_url, :official_url, safe_url: true
  validates :linkedin_url, safe_url: { hosts: %w[linkedin.com] }
  validates :description, length: { maximum: DESCRIPTION_MAX_LENGTH }
  validates :notes, length: { maximum: NOTES_MAX_LENGTH }
  validates :salary_min, :salary_max, numericality: { in: SALARY_RANGE }, allow_nil: true
  validates :salary_currency, format: { with: /\A[A-Z]{3}\z/, message: :invalid_currency }, allow_nil: true
  validate :salary_range_must_be_ordered
  validate :company_must_belong_to_user
  validate :source_url_must_be_new, if: :will_save_change_to_normalized_url?

  # Callbacks
  before_validation -> { self.normalized_url = UrlNormalizer.call(source_url) }, if: :will_save_change_to_source_url?

  # Scopes
  scope :recent_activity, -> { order(last_activity_at: :desc, id: :desc) }

  # Instance methods

  # Remembers which extractable fields the user is changing. Call before saving a user's edit.
  def record_user_edits
    self.user_edited_fields = user_edited_fields | (changed & EXTRACTABLE_FIELDS)
  end

  private

  # The unique index is the real guard; this gives the form a readable error (spec A3).
  def source_url_must_be_new
    return if normalized_url.nil?

    errors.add(:source_url, :duplicate_url) if self.class.where(user_id:, normalized_url:).where.not(id:).exists?
  end

  def salary_range_must_be_ordered
    return unless salary_min.is_a?(Numeric) && salary_max.is_a?(Numeric)

    errors.add(:salary_max, :below_minimum) if salary_max < salary_min
  end

  def company_must_belong_to_user
    return if company_id.blank?

    errors.add(:company_id, :invalid) unless Company.exists?(id: company_id, user_id:)
  end
end
