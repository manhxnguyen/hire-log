FactoryBot.define do
  factory :application do
    user
    sequence(:title) { |n| "Rails Engineer #{n}" }

    trait :with_company do
      company { association :company, user: }
    end
  end

  factory :application_contact do
    application
    contact { association :contact, user: application.user }
    role { 'hr' }
  end
end
