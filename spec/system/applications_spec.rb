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
end
