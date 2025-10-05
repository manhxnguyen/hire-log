class Application < ApplicationRecord
  STATUSES = %w[saved applied interviewing offer rejected withdrawn].freeze

  # Associations
  belongs_to :job
  has_one :company, through: :job
  has_many :interview_rounds, dependent: :destroy

  # Validations
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :hr_linkedin, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: 'must be a valid URL' }, allow_nil: true
  validates :referral_linkedin, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: 'must be a valid URL' }, allow_nil: true

  # Callbacks
  before_validation :set_applied_at, if: -> { status_changed? && status == 'applied' && applied_at.nil? }

  # Scopes
  scope :by_status, ->(status) { where(status: status) }
  scope :with_referral, -> { where(asked_referral: true) }
  scope :recent, -> { order(applied_at: :desc) }
  scope :upcoming_interviews, -> { joins(:interview_rounds).where('interview_rounds.interview_date >= ?', Time.current).distinct }
  scope :active, -> { where.not(status: %w[rejected withdrawn]) }

  # Instance methods
  def next_interview
    interview_rounds.where('interview_date >= ?', Time.current).order(:interview_date).first
  end

  def past_interviews
    interview_rounds.where('interview_date < ?', Time.current).order(interview_date: :desc)
  end

  def interview_count
    interview_rounds.count
  end

  def human_readable_status
    status.titleize
  end

  def days_since_applied
    return nil unless applied_at.present?
    ((Time.current - applied_at) / 1.day).to_i
  end

  def company_name
    job.company.name
  end

  def job_title
    job.job_title
  end

  private

  def set_applied_at
    self.applied_at = Time.current
  end
end
