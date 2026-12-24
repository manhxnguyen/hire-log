RSpec.describe ExportJob do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }
  let(:export) { create(:export, user:) }

  def reloaded = Export.find(export.id)

  it 'makes the file' do
    create(:application, user:, title: 'Rails developer')

    described_class.perform_now(export)

    expect(reloaded).to have_attributes(status: 'done', row_count: 1)
    expect(reloaded.file.download.force_encoding('UTF-8')).to include('Rails developer')
    expect(reloaded.file.content_type).to eq('text/csv')
  end

  it 'makes a PDF' do
    export.update!(format: 'pdf')

    described_class.perform_now(export)

    expect(reloaded.file.download).to start_with('%PDF')
  end

  it 'does not make a finished export again' do
    export.done!

    expect { described_class.perform_now(export) }.not_to change(ActiveStorage::Blob, :count)
  end

  it 'marks the export as failed after two attempts' do
    allow(Exports::Csv).to receive(:call).and_raise('disk full')

    perform_enqueued_jobs { described_class.perform_later(export) }

    expect(Exports::Csv).to have_received(:call).twice
    expect(reloaded).to be_failed
  end

  it 'succeeds when only the first attempt fails' do
    calls = 0
    allow(Exports::Csv).to receive(:call) { (calls += 1) == 1 ? raise('hiccup') : 'text' }

    perform_enqueued_jobs { described_class.perform_later(export) }

    expect(reloaded).to be_done
  end

  it 'leaves no file behind when the export is deleted while it is made' do
    allow(Exports::Csv).to receive(:call) { Export.find(export.id).remove! && 'text' }

    expect { described_class.perform_now(export) }.not_to change(ActiveStorage::Blob, :count)
    expect(ActiveStorage::Attachment.count).to eq(0)
  end

  it 'is dropped when the export was deleted before it started' do
    described_class.perform_later(export)
    export.destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
