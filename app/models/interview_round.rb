class InterviewRound < ApplicationRecord
  INTERVIEW_TYPES = %w[phone_screening technical behavioral culture_fit panel final].freeze

  # Associations
  belongs_to :application
  has_one :job, through: :application
  has_one :company, through: :job

  # Validations
  validates :round_name, presence: true
  validates :interview_type, inclusion: { in: INTERVIEW_TYPES }, allow_nil: true
  validate :interview_date_cannot_be_in_past, on: :create

  # Scopes
  scope :upcoming, -> { where('interview_date >= ?', Time.current).order(:interview_date) }
  scope :past, -> { where('interview_date < ?', Time.current).order(interview_date: :desc) }
  scope :by_type, ->(type) { where(interview_type: type) }
  scope :chronological, -> { order(:interview_date) }

  # Instance methods
  def is_upcoming?
    interview_date.present? && interview_date >= Time.current
  end

  def is_past?
    interview_date.present? && interview_date < Time.current
  end

  def human_readable_type
    interview_type&.humanize
  end

  def formatted_date
    interview_date&.strftime('%B %d, %Y at %I:%M %p')
  end

  private

  def interview_date_cannot_be_in_past
    if interview_date.present? && interview_date < Time.current
      errors.add(:interview_date, "can't be in the past")
    end
  end
end
