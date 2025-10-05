FactoryBot.define do
  factory :company do
    name { "MyString" }
    website { "MyString" }
    notes { "MyText" }
    rating { 1 }
    location { "MyString" }
    company_type { "MyString" }
  end
end
