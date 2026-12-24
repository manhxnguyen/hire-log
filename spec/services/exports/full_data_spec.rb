RSpec.describe Exports::FullData do
  let(:user) { create_full_account(email_address: 'jane@example.com') }

  # File names and contents of the ZIP.
  def files
    export = create(:export, user:, format: 'full', filters: { range: 'all' })
    content = described_class.call(Exports::Source.new(export))
    Zip::File.open_buffer(StringIO.new(content)).to_h { [ it.name, it.get_input_stream.read.force_encoding('UTF-8') ] }
  end

  it 'has a JSON file for every table with user data, and a spreadsheet' do
    create_full_account(email_address: 'other@example.com')
    json, rest = files.partition { |name, _| name.end_with?('.json') }.map(&:to_h)
    tables = json.transform_values { JSON.parse(it) }

    expected = row_counts.keys - %w[exports active_storage_attachments active_storage_blobs]
    expect(tables.keys.map { it.delete_suffix('.json') }).to match_array(expected)
    expect(tables.values.map(&:size)).to all(eq(1)) # nothing of the other user
    expect(tables['users.json'].first).to include('email_address' => 'jane@example.com')
    expect(tables['applications.json'].first).to include('title' => 'Kỹ sư Ruby', 'description' => 'We use Rails')
    expect(rest.keys).to eq([ 'applications.csv' ])
    expect(rest['applications.csv']).to include('Kỹ sư Ruby', 'Ánh Dương')
  end

  it 'leaves out secrets' do
    all = files.values.join

    expect(all).not_to include('password_digest')
    expect(all).not_to include('anthropic_api_key')
    expect(all).not_to include(user.anthropic_api_key)
    expect(all).not_to include(user.password_digest)
  end

  it 'writes valid JSON for no rows and for several batches' do
    stub_const("#{described_class}::BATCH_SIZE", 2)
    4.times { create(:application, user:) }
    Contact.where(user_id: user.id).delete_all

    expect(JSON.parse(files['applications.json']).size).to eq(5)
    expect(JSON.parse(files['contacts.json'])).to eq([])
  end
end
