RSpec.describe JobExtraction::Fill do
  let(:user) { create(:user) }
  let(:application) { create(:application, user:, title: nil, source_url: 'https://acme.com/jobs/1', extraction_status: 'processing') }
  let(:data) do
    JobExtraction::JobData.build(title: 'Rails Engineer', company_name: 'Acme', company_website: 'https://acme.com', description: '<p>Rails</p>',
                                 location_type: 'remote', salary: { min: 100, max: 200, currency: 'USD', period: 'year' })
  end

  def fill(data) = described_class.call(Application.find(application.id), data)

  def saved = Application.find(application.id)

  it 'fills in the fields and the company' do
    fill(data)

    expect(saved).to have_attributes(title: 'Rails Engineer', description: 'Rails', location_type: 'remote', employment_type: nil, salary_min: 100,
                                     extraction_status: 'done', extraction_error: nil, user_edited_fields: [])
    expect(Company.find(saved.company_id)).to have_attributes(name: 'Acme', domain: 'acme.com', user_id: user.id)
  end

  it "uses the user's existing company" do
    company = create(:company, user:, name: 'ACME Inc.')

    expect { fill(data) }.not_to change(Company, :count)
    expect(saved.company_id).to eq(company.id)
  end

  it 'never changes what the user edited, even while the page was being read' do
    stale = Application.find(application.id)
    Applications::Save.call(user.applications.find(application.id), ActionController::Parameters.new(title: 'My title', company_name: 'Mine', salary_min: 5).permit!)

    described_class.call(stale, data)

    expect(saved).to have_attributes(title: 'My title', salary_min: 5, salary_max: nil, salary_currency: nil, description: 'Rails')
    expect(Company.pluck(:name)).to eq([ 'Mine' ])
  end

  it 'asks for the rest when something important is missing' do
    fill(data.with(description: nil))

    expect(saved).to have_attributes(title: 'Rails Engineer', extraction_status: 'needs_review', extraction_error: 'incomplete')
  end

  it 'replaces an earlier salary as a whole, and keeps it when there is none now' do
    fill(data)
    fill(data.with(salary_min: 50, salary_max: nil, salary_currency: nil, salary_period: 'hour'))
    expect(saved).to have_attributes(salary_min: 50, salary_max: nil, salary_currency: nil, salary_period: 'hour')

    fill(data.with(salary_min: nil, salary_max: nil, salary_currency: nil, salary_period: nil))
    expect(saved.salary_min).to eq(50)
  end

  it 'drops a value that is not valid and keeps the others' do
    fill(data.with(location_type: 'moon', title: 'a' * 301))

    expect(saved).to have_attributes(location_type: nil, title: nil, description: 'Rails', extraction_error: 'incomplete')
  end

  it 'reports a problem only when the main details are missing, or may be wrong' do
    results = [ 'daily_limit', 'ai_billing', 'suspicious' ].flat_map do |problem|
      [ data, data.with(description: nil) ].map do |read|
        Application.where(id: application.id).update_all(title: nil, company_id: nil, description: nil)
        described_class.call(Application.find(application.id), read, problem:)
        [ saved.extraction_status, saved.extraction_error ]
      end
    end

    expect(results).to eq([ [ 'done', nil ], %w[needs_review daily_limit], [ 'done', nil ], %w[failed ai_billing],
                            %w[needs_review suspicious], %w[needs_review suspicious] ])
  end
end
