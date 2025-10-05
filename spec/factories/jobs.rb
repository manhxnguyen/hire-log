FactoryBot.define do
  factory :job do
    company { nil }
    job_id { "MyString" }
    job_title { "MyString" }
    job_description { "MyText" }
    jd_linkedin_link { "MyString" }
    jd_official_link { "MyString" }
    location_type { "MyString" }
    employment_type { "MyString" }
    salary_min { "9.99" }
    salary_max { "9.99" }
    salary_currency { "MyString" }
    notes { "MyText" }
  end
end
