RSpec.describe JobExtractionJob do
  let(:url) { 'https://acme.com/jobs/1' }
  let(:application) { create(:application, title: nil, source_url: url, extraction_status: 'pending') }
  let(:job_page) { "<main><h1>Rails Engineer</h1><p>#{'We use Rails. ' * 50}</p></main>" }

  def saved = Application.where(id: application.id).pick(:extraction_status, :extraction_error)

  def job_posting(**fields)
    posting = { '@type' => 'JobPosting', title: 'Rails Engineer', description: '<p>We use Rails.</p>',
                hiringOrganization: { name: 'Acme', sameAs: 'https://acme.com' } }.merge(fields)
    %(<script type="application/ld+json">#{posting.to_json}</script>)
  end

  it 'fills in the application from the JSON-LD of the page' do
    stub_page(url, body: job_posting) # almost no text, but the data is there

    described_class.perform_now(Application.find(application.id))

    expect(saved).to eq([ 'done', nil ])
    expect(Application.where(id: application.id).pick(:title, :source)).to eq([ 'Rails Engineer', 'company_site' ])
  end

  it 'knows LinkedIn, and leaves the source open when it is not clear' do
    { 'https://www.linkedin.com/jobs/view/1' => 'linkedin', 'https://careers.acme.com/1' => 'company_site', 'https://jobs.example.com/1' => nil }.each do |page, source|
      stub_page(page, body: job_posting)
      imported = create(:application, title: nil, source_url: page, extraction_status: 'pending')

      described_class.perform_now(Application.find(imported.id))

      expect(Application.where(id: imported.id).pick(:extraction_status, :source)).to eq([ 'done', source ])
    end
  end

  it 'uses the job board, and the page itself when the board does not help' do
    board_url = 'https://boards.greenhouse.io/acme/jobs/1'
    api = 'https://boards-api.greenhouse.io/v1/boards/acme/jobs/1?pay_transparency=true'
    json = { 'Content-Type' => 'application/json' }
    imported = create(:application, title: nil, source_url: board_url, extraction_status: 'pending')
    result = -> { Application.where(id: imported.id).pick(:extraction_status, :extraction_error, :title) }
    run = lambda do
      Application.where(id: imported.id).update_all(extraction_status: 'pending')
      described_class.perform_now(Application.find(imported.id))
      result.call
    end

    stub_page(api, status: 404, headers: json)
    expect(run.call).to eq([ 'needs_review', 'not_found', nil ])

    stub_page(api, status: 403, headers: json)
    stub_page(board_url, body: job_posting(title: 'From the page'))
    expect(run.call).to eq([ 'done', nil, 'From the page' ])

    stub_page(api, body: { title: 'From the board', company_name: 'Acme', content: '&lt;p&gt;Hi&lt;/p&gt;' }.to_json, headers: json)
    expect(run.call).to eq([ 'done', nil, 'From the board' ])
  end

  it 'asks for a manual import of a page without job data' do
    stub_page(url, body: job_page)

    described_class.perform_now(application)

    expect(saved).to eq(%w[needs_review unavailable])
  end

  it 'tells why a page could not be read' do
    {
      { status: 403 } => 'blocked', { status: 404 } => 'not_found', { body: '<div id="app"></div>' } => 'needs_javascript',
      { status: 503, headers: { 'cf-mitigated' => 'challenge' } } => 'blocked',
      { headers: { 'Content-Type' => 'application/pdf' } } => 'unsupported_type',
      { status: 302, headers: { 'Location' => 'http://169.254.169.254/' } } => 'forbidden_address'
    }.each do |page, reason|
      stub_page(url, **page)
      Application.where(id: application.id).update_all(extraction_status: 'pending')

      described_class.perform_now(Application.find(application.id))

      expect(saved).to eq([ 'needs_review', reason ])
    end
  end

  it 'tries a silent or broken site three times before it gives up' do
    request = stub_page(url, status: 502)

    described_class.perform_later(application)
    perform_enqueued_jobs
    expect(saved).to eq([ 'processing', nil ])

    2.times { perform_enqueued_jobs }
    expect(saved).to eq(%w[failed unreachable])
    expect(request).to have_been_requested.times(3)
  end

  it 'does not count as activity of the user' do
    stub_page(url, body: job_page)
    Application.where(id: application.id).update_all(last_activity_at: 1.day.ago)

    expect { described_class.perform_now(Application.find(application.id)) }
      .not_to change { Application.where(id: application.id).pick(:last_activity_at) }
  end

  it 'leaves an application alone that is already handled' do
    Application.where(id: application.id).update_all(extraction_status: 'done')

    described_class.perform_now(Application.find(application.id))

    expect(saved).to eq([ 'done', nil ])
  end

  it 'marks the application as failed when something unexpected happens' do
    allow(SafeFetcher).to receive(:call).and_raise('boom')

    expect { described_class.perform_now(application) }.to raise_error('boom')
    expect(saved).to eq(%w[failed unexpected])
  end

  it 'is dropped when the application was deleted' do
    described_class.perform_later(application)
    Application.find(application.id).destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
