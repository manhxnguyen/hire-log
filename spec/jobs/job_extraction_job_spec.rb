RSpec.describe JobExtractionJob do
  let(:application) { create(:application, title: nil, source_url: 'https://acme.com/jobs/1', extraction_status: 'pending') }

  def saved = Application.where(id: application.id).pick(:extraction_status, :extraction_error)

  it 'asks for a manual import while reading pages is not available' do
    described_class.perform_now(application)

    expect(saved).to eq(%w[needs_review unavailable])
  end

  it 'does not count as activity of the user' do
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
    allow(application).to receive(:finish_extraction!).and_call_original
    allow(application).to receive(:finish_extraction!).with('needs_review', error: 'unavailable').and_raise('boom')

    expect { described_class.perform_now(application) }.to raise_error('boom')
    expect(saved).to eq(%w[failed unexpected])
  end

  it 'is dropped when the application was deleted' do
    described_class.perform_later(application)
    Application.find(application.id).destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
