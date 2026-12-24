FactoryBot.define do
  factory :llm_usage do
    user
    model { Llm::MODEL }
    input_tokens { 1000 }
    output_tokens { 200 }
    success { true }
  end
end
