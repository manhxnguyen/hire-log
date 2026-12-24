RSpec.describe 'Companies and contacts' do
  it 'adds a company, a contact at it, and deletes the company', :js do
    sign_in create(:user)

    click_on 'Companies'
    click_on 'New company'
    fill_in 'Name', with: 'Acme'
    fill_in 'Website', with: 'acme.com'
    select '4 out of 5', from: 'Rating'
    fill_in 'Notes', with: '**Great** team'
    click_on 'Save'
    expect(page).to have_text('Company added.')
    expect(page).to have_css('strong', text: 'Great')

    click_on 'New contact'
    expect(page).to have_select('Company', selected: 'Acme')
    fill_in 'Name', with: 'Jane Doe'
    select 'Recruiter', from: 'Role'
    click_on 'Save'
    expect(page).to have_text('Contact added.')

    click_on 'Acme'
    expect(page).to have_css('h1', text: 'Acme')
    accept_confirm { click_on 'Delete' }
    expect(page).to have_text('Company deleted.')

    click_on 'Contacts'
    expect(page).to have_text('Jane Doe')
    expect(page).to have_no_text('Acme')
  end
end
