RSpec.describe 'Exports', :js do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  it 'exports the filtered list and offers the file when it is ready' do
    create(:application, user:, title: 'Kept', status: 'offer')
    create(:application, user:, title: 'Dropped', status: 'applied')
    sign_in user
    visit applications_path(status: [ 'offer' ])

    click_on 'Export CSV'
    expect(page).to have_text('Preparing CSV…')
    expect(page).to have_current_path(applications_path(status: [ 'offer' ]))

    perform_enqueued_jobs
    perform_enqueued_jobs # the refresh of the page

    expect(page).to have_link('Download CSV (1 application)')
    content = Export.sole.file.download.force_encoding('UTF-8')
    expect(content).to include('Kept').and(not_include('Dropped'))

    click_on 'Remove this export'
    expect(page).to have_no_link('Download CSV')
  end
end
