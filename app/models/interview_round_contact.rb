# Links an interviewer (a contact) to an interview round.
class InterviewRoundContact < ApplicationRecord
  # Associations
  belongs_to :interview_round
  belongs_to :contact

  # Validations
  validates :contact_id, uniqueness: { scope: :interview_round_id }
end
