RSpec.describe Llm::JobSchema do
  def parse(**answer) = described_class.parse(AnthropicHelpers::JOB_ANSWER.merge(answer).to_json)

  it 'asks for every field, and for the description only when needed' do
    schema = described_class.build(description: true)
    expect(schema).to include(additionalProperties: false, required: AnthropicHelpers::JOB_ANSWER.keys.map(&:to_s))

    expect(described_class.build(description: false)[:required]).to eq(schema[:required] - %w[description])
  end

  it 'turns the answer into job data' do
    expect(parse).to have_attributes(title: 'Rails Engineer', company_name: 'Acme', location_type: 'remote', employment_type: 'full_time',
                                     salary_min: 100_000, salary_max: 120_000, salary_currency: 'USD', salary_period: 'year')
  end

  it 'drops single values that are not allowed' do
    expect(parse(location_type: 'moon', employment_type: 7, salary_min: -1, salary_max: 'lots', title: [ 'x' ], company_name: 'a' * 5000))
      .to have_attributes(location_type: nil, employment_type: nil, salary_min: nil, salary_max: nil, salary_currency: nil, title: nil,
                          company_name: 'a' * Company::NAME_MAX_LENGTH)
    expect(parse(salary_period: 'day').salary_min).to be_nil
  end

  it 'keeps the Markdown of the description but no HTML' do
    description = parse(description: "# Job\n\n- Ruby <b>3</b>\n- a < b & c<img src=x onerror=alert(1)>\n").description

    expect(description).to eq("# Job\n\n- Ruby 3\n- a < b & c")
    expect(parse(description: 'a' * 200_000).description.length).to eq(Application::DESCRIPTION_MAX_LENGTH)
  end

  it 'reports a page that is not one job' do
    expect { parse(is_job_posting: false) }.to raise_error(Llm::Error) { expect(it.reason).to eq('unavailable') }
  end

  it 'is nil for anything else' do
    [ nil, '', 'Sure! Here', '[]', '{}', '{"title":"x"}', '{"is_job_posting":"yes"}' ].each { |json| expect(described_class.parse(json)).to be_nil }
  end
end
