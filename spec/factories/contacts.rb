FactoryBot.define do
  factory :contact do
    user
    sequence(:name) { |n| "Contact #{n}" }
    role { 'recruiter' }

    trait :with_company do
      company { association :company, user: }
    end
  end
end
