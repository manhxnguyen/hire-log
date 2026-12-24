FactoryBot.define do
  factory :export do
    user
    # Not `format 'csv'`: `format` is a Ruby method.
    add_attribute(:format) { 'csv' }

    trait :done do
      status { 'done' }
      row_count { 1 }
      file { { io: StringIO.new('content'), filename: 'export.csv', content_type: 'text/csv' } }
    end
  end
end
