RSpec.describe 'Exports' do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'requires sign-in' do
    export = create(:export, :done, user:)
    delete session_path

    post exports_path, params: { export: { format: 'csv' } }
    expect(response).to redirect_to(new_session_path)
    get download_export_path(export)
    expect(response).to redirect_to(new_session_path)
  end

  it 'starts an export of the filtered list in the background' do
    expect { post exports_path, params: { q: 'ruby', status: [ 'offer', 'nonsense' ], range: '90d', evil: '1', export: { format: 'pdf' } } }
      .to have_enqueued_job(ExportJob)

    expect(Export.find_by!(user:)).to have_attributes(format: 'pdf', status: 'pending', filters: { 'q' => 'ruby', 'status' => [ 'offer' ], 'range' => '90d' })
    expect(response).to redirect_to(applications_path)
  end

  it 'goes back to the page it came from, but never to another site' do
    post exports_path, params: { export: { format: 'csv' } }, headers: { 'Referer' => kanban_url(status: [ 'offer' ]) }
    expect(response).to redirect_to(kanban_url(status: [ 'offer' ]))

    post exports_path, params: { export: { format: 'csv' } }, headers: { 'Referer' => 'https://evil.test/' }
    expect(response).to redirect_to(applications_path)
  end

  it 'refuses unknown formats' do
    [ { export: { format: 'exe' } }, { export: { format: { a: 1 } } }, { export: 'csv' }, {} ].each do |params|
      expect { post exports_path, params: }.not_to change(Export, :count)
      expect(response.status).to be_in([ 400, 422 ])
    end
  end

  it 'shows the progress above the list and the board' do
    create(:application, user:)
    done = create(:export, :done, user:)
    create(:export, user:, format: 'pdf')
    create(:export, user:, status: 'failed')
    create(:export, :done)

    [ applications_path, kanban_path ].each do |path|
      get path
      panel = Nokogiri::HTML5(response.body).at_css('#exports')
      expect(panel.text.squish).to include('Download CSV (1 application)', 'Preparing PDF…', 'CSV export failed. Please try again.')
      expect(panel.css('a').map { it['href'] }).to eq([ download_export_path(done) ])
    end
  end

  it 'passes the filters of the page to the buttons' do
    create(:application, user:)
    get applications_path(status: [ 'offer' ], range: 'all')

    fields = Nokogiri::HTML5(response.body).css('#export_pdf input[type=hidden]').to_h { [ it['name'], it['value'] ] }
    expect(fields).to include('status[]' => 'offer', 'range' => 'all', 'export[format]' => 'pdf')
  end

  it 'downloads a finished export as a file' do
    get download_export_path(create(:export, :done, user:))

    expect(response.body).to eq('content')
    expect(response.media_type).to eq('text/csv')
    expect(response.headers['Content-Disposition']).to match(/\Aattachment; filename="hirelog-applications-\d{4}-\d\d-\d\d\.csv"/)
  end

  it 'has nothing to download before it is done, or after a day' do
    get download_export_path(create(:export, user:))
    expect(response).to have_http_status(:not_found)

    get download_export_path(travel_to(25.hours.ago) { create(:export, :done, user:) })
    expect(response).to have_http_status(:not_found)
  end

  it "does not give access to other users' exports" do
    theirs = create(:export, :done)

    get download_export_path(theirs)
    expect(response).to have_http_status(:not_found)
    delete export_path(theirs)
    expect(response).to have_http_status(:not_found)
    expect(Export.exists?(theirs.id)).to be(true)
  end

  it 'has no public addresses for stored files' do
    expect(Rails.application.routes.url_helpers).not_to respond_to(:rails_blob_path)
    get "/rails/active_storage/blobs/redirect/#{create(:export, :done, user:).file.blob.signed_id}/export.csv"
    expect(response).to have_http_status(:not_found)
  end

  it 'removes an export' do
    export = create(:export, :done, user:)

    delete export_path(export)

    expect(response).to redirect_to(applications_path)
    expect(Export.exists?(export.id)).to be(false)
  end
end
