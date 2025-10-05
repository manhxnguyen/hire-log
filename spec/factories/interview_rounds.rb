FactoryBot.define do
  factory :interview_round do
    job_application { nil }
    round_name { "MyString" }
    interview_date { "2025-10-04 22:12:34" }
    interviewers { "MyString" }
    interview_type { "MyString" }
    notes { "MyText" }
    feedback { "MyText" }
  end
end
