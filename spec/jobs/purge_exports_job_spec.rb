RSpec.describe PurgeExportsJob do
  include ActiveJob::TestHelper

  it 'deletes exports and their files after a day' do
    old = travel_to(25.hours.ago) { create(:export, :done) }
    recent = create(:export, :done)
    blob = old.file.blob

    perform_enqueued_jobs { described_class.perform_now }

    expect(Export.ids).to eq([ recent.id ])
    expect(blob.service.exist?(blob.key)).to be(false)
  end
end
