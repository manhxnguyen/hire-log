RSpec.describe Applications::CreateFromUrl do
  let(:user) { create(:user) }

  def call(url) = described_class.call(user:, url:)

  it 'saves the URL as a wishlist application and queues reading it' do
    result = nil
    expect { result = call(' jobs.lever.co/acme/42?utm_source=x ') }.to have_enqueued_job(JobExtractionJob).on_queue('extraction')

    expect(result.outcome).to eq(:created)
    expect(result.application).to have_attributes(
      user_id: user.id, title: nil, status: 'wishlist', applied_at: nil, extraction_status: 'pending',
      source_url: 'https://jobs.lever.co/acme/42?utm_source=x', normalized_url: 'https://jobs.lever.co/acme/42'
    )
  end

  it "returns the user's existing application for the same job, also one added by hand" do
    existing = create(:application, user:, source_url: 'http://www.jobs.lever.co/acme/42/')

    result = nil
    expect { result = call('https://jobs.lever.co/acme/42?ref=mail') }.not_to have_enqueued_job(JobExtractionJob)
    expect(Application.count).to eq(1)
    expect(result).to have_attributes(outcome: :duplicate, application: existing)
  end

  it 'lets another user save the same job' do
    create(:application, source_url: 'https://jobs.lever.co/acme/42')

    expect(call('https://jobs.lever.co/acme/42').outcome).to eq(:created)
  end

  it 'finds the winner when the same URL is submitted twice at once' do
    winner = create(:application, user:, source_url: 'https://jobs.lever.co/acme/42')
    applications = user.applications
    allow(user).to receive(:applications).and_return(applications)
    allow(applications).to receive(:find_by).and_return(nil) # checked before the other request saved it

    expect(call('https://jobs.lever.co/acme/42')).to have_attributes(outcome: :duplicate, application: winner)
  end

  it 'refuses anything that is not a web address' do
    [ nil, '', 'hello world', 'javascript:alert(1)', 'ftp://acme.com', 'http://localhost/x', 'http://127.0.0.1/', "https://acme.com/#{'a' * 2048}" ].each do |url|
      expect(call(url).outcome).to eq(:invalid), "expected #{url.inspect} to be refused"
    end
    expect(Application.count).to eq(0)
  end
end
