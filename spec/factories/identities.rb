FactoryBot.define do
  factory :identity do
    user
    provider { 'google_oauth2' }
    sequence(:uid) { |n| "google-uid-#{n}" }
  end
end
