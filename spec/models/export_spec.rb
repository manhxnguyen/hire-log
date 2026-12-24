RSpec.describe Export do
  include ActiveJob::TestHelper

  it 'only accepts known formats' do
    expect(build(:export)).to be_valid
    expect(build(:export, format: 'exe')).not_to be_valid
  end

  it 'refreshes the list of its user when it changes' do
    export = create(:export)

    expect { export.done! }.to have_enqueued_job(Turbo::Streams::BroadcastStreamJob)
  end

  it 'is deleted with its user, and so is the file' do
    export = create(:export, :done)
    blob = export.file.blob

    perform_enqueued_jobs { User.find(export.user_id).destroy! }

    expect(described_class.exists?(export.id)).to be(false)
    expect(blob.service.exist?(blob.key)).to be(false)
  end
end
