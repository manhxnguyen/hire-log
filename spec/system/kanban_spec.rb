RSpec.describe 'Kanban board', :js do
  let(:user) { create(:user) }

  it 'moves a card with its status menu, also one that was loaded later' do
    stub_const('Applications::Board::PAGE_SIZE', 1)
    travel_to(1.hour.ago) { create(:application, user:, title: 'Second', status: 'applied') }
    create(:application, user:, title: 'First', status: 'applied')
    sign_in user
    click_on 'Kanban', match: :first
    expect(page).to have_css('#column_applied li', count: 1)

    click_on 'Load more'
    expect(page).to have_css('#column_applied li', count: 2)
    select 'Interviewing', from: 'Status of Second'

    expect(page).to have_text('Moved “Second” to Interviewing.')
    expect(page).to have_css('#column_interviewing li', text: 'Second')
    expect(page).to have_css('#column_applied li', count: 1)
    expect(page).to have_css('#column_applied h2', text: '1')
  end

  it 'keeps the cards that were loaded later when the board refreshes' do
    stub_const('Applications::Board::PAGE_SIZE', 1)
    %w[First Second Third].each_with_index { |title, i| travel_to(i.hours.ago) { create(:application, user:, title:, status: 'applied') } }
    sign_in user
    visit kanban_path
    click_on 'Load more'
    expect(page).to have_css('#column_applied li', text: 'Second')

    select 'Offer', from: 'Status of First'

    expect(page).to have_css('#column_offer li', text: 'First')
    expect(page).to have_css('#column_applied li', text: 'Third')
    expect(page).to have_css('#column_applied li', count: 2)
  end

  it 'opens the closed column and keeps it open while moving cards' do
    create(:application, user:, title: 'Silence', status: 'ghosted')
    create(:application, user:, title: 'Offer', status: 'offer')
    sign_in user
    visit kanban_path
    click_on 'Show closed'
    expect(page).to have_css('#column_closed li', text: 'Silence')

    select 'Rejected', from: 'Status of Offer'

    expect(page).to have_css('#column_closed li[id^=card]', count: 2)
    click_on 'Offer'
    expect(page).to have_css('h1', text: 'Offer')
  end
end
