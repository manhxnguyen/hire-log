FactoryBot.define do
  factory :application do
    job { nil }
    status { "MyString" }
    hr_name { "MyString" }
    hr_linkedin { "MyString" }
    asked_referral { false }
    referral_name { "MyString" }
    referral_linkedin { "MyString" }
    notes { "MyText" }
    applied_at { "2025-10-04 22:25:25" }
  end
end
