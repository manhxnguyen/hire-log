FactoryBot.define do
  factory :interview_round do
    application
    interview_type { 'technical' }
  end

  factory :interview_round_contact do
    interview_round
    contact { association :contact, user: interview_round.application.user }
  end
end
