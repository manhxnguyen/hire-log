RSpec.describe 'Applications' do
  it 'adds an application, links an HR contact in place and records a status change', :js do
    sign_in create(:user)

    click_on 'Applications'
    click_on 'New application'
    fill_in 'Job title', with: 'Rails Engineer'
    fill_in 'Company', with: 'Acme'
    fill_in 'Job description', with: 'We use **Hotwire**'
    click_on 'Save'
    expect(page).to have_text('Application added.')
    expect(page).to have_link('Acme')
    expect(page).to have_css('strong', text: 'Hotwire')

    click_on 'Add'
    expect(page).to have_text('Contact must exist')
    fill_in 'Or a new contact', with: 'Jane Doe'
    click_on 'Add'
    expect(page).to have_link('Jane Doe')
    expect(page).to have_no_text('Contact must exist')

    click_on 'Edit'
    select 'Applied', from: 'Status'
    click_on 'Save'
    expect(page).to have_text('Application saved.')
    within('#status_history') { expect(page).to have_css('li', count: 2) }

    click_on 'Jane Doe'
    expect(page).to have_css('h1', text: 'Jane Doe')
  end

  it 'filters as soon as a filter changes, keeps the URL clean and works with Back', :js do
    user = create(:user)
    create(:application, user:, title: 'Offer job', status: 'offer')
    create(:application, user:, title: 'Wish job')
    create(:application, user:, title: 'Old job', applied_at: 1.year.ago)
    sign_in user
    click_on 'Applications'
    expect(page).to have_no_text('Old job')

    check 'Offer'
    expect(page).to have_no_text('Wish job')
    expect(page).to have_text('Offer job')
    expect(Rack::Utils.parse_nested_query(URI(page.current_url).query)).to include('status' => %w[offer])
    expect(page.current_url).not_to include('company_id')
    expect(page.evaluate_script('document.activeElement.id')).to eq('filter_status_offer')

    page.go_back
    expect(page).to have_text('Wish job')
    expect(page).to have_unchecked_field('Offer')

    select 'Custom dates', from: 'Date range'
    expect(page).to have_field('From')
    expect(page).to have_text('Old job')

    click_on 'Clear filters'
    expect(page).to have_no_text('Old job')
  end
end
