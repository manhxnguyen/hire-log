FactoryBot.define do
  factory :company do
    user
    sequence(:name) { |n| "Company #{n}" }
  end
end
