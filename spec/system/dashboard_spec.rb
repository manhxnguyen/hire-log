RSpec.describe 'Dashboard', :js do
  include ActiveJob::TestHelper

  it 'changes the period, opens a status and refreshes when an application changes' do
    user = create(:user)
    create(:application, user:, title: 'Old', status: 'applied', applied_at: 60.days.ago)
    recent = create(:application, user:, title: 'Recent', status: 'applied')
    sign_in user
    expect(page).to have_css('#stat_total', text: '2')

    select 'Last 30 days', from: 'Date range'
    expect(page).to have_css('#stat_total', text: '1')
    expect(page).to have_current_path(/range=30d/)

    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    perform_enqueued_jobs { Application.find(recent.id).update!(status: 'offer') }
    expect(page).to have_css('#stat_offers', text: '1')

    within('#by_status') { click_on 'Offer' }
    expect(page).to have_css('tbody tr', count: 1, text: 'Recent')
  end
end
