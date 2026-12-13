FactoryBot.define do
  factory :user do
    sequence(:email_address) { |n| "user#{n}@example.com" }
    password { 'correct-horse-battery' }

    trait :with_api_key do
      anthropic_api_key { 'sk-ant-api03-factorykey0123456789abcdWXYZ' }
      api_key_validated_at { Time.current }
    end
  end
end
