# One interview of an application (spec §3.4).
class InterviewRound < ApplicationRecord
  NAME_MAX_LENGTH = 200
  NOTES_MAX_LENGTH = 20_000
  POSITIONS = (1..99)
  SCHEDULE_YEARS = (2000..2100)

  # What the form shows as ticked; InterviewRounds::Save turns it into interviewers.
  attr_writer :picked_interviewer_ids
  # Name typed in the form for an interviewer who is not a contact yet.
  attr_accessor :new_interviewer

  # Associations
  belongs_to :application
  has_many :interview_round_contacts, dependent: :delete_all
  has_many :interviewers, -> { alphabetical }, through: :interview_round_contacts, source: :contact

  # Enums
  enum :interview_type, %w[phone_screen technical behavioral culture_fit system_design hiring_manager other].index_by(&:itself),
       prefix: :type, validate: { allow_nil: true }
  enum :outcome, %w[pending passed failed].index_by(&:itself), default: 'pending', validate: true

  # Normalizations
  normalizes :name, with: ->(name) { name.squish.presence }
  normalizes :interview_type, with: ->(type) { type.presence }
  normalizes :notes, with: Application::MULTILINE

  # Validations
  validates :position, numericality: { only_integer: true, in: POSITIONS }
  validates :name, length: { maximum: NAME_MAX_LENGTH }
  validates :notes, length: { maximum: NOTES_MAX_LENGTH }
  validate :scheduled_at_must_be_realistic

  # Callbacks
  before_validation :take_next_position, on: :create, if: -> { position_before_type_cast.blank? }

  # Scopes
  scope :in_order, -> { order(:position, arel_table[:scheduled_at].asc.nulls_last, :id) }

  scope :outcome_pending_between, ->(from, to) { pending.where(scheduled_at: from..to).order(:scheduled_at, :id) }

  # Class methods

  # Number for the next round of an application: one after its last round.
  def self.next_position(application_id)
    (where(application_id:).maximum(:position).to_i + 1).clamp(POSITIONS)
  end

  # Instance methods
  def picked_interviewer_ids
    @picked_interviewer_ids ||= InterviewRoundContact.where(interview_round_id: id).pluck(:contact_id)
  end

  private

  def take_next_position
    self.position = self.class.next_position(application_id)
  end

  def scheduled_at_must_be_realistic
    errors.add(:scheduled_at, :invalid) if scheduled_at && !scheduled_at.year.in?(SCHEDULE_YEARS)
  end
end
