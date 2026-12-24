RSpec.describe 'Interview rounds' do
  it 'adds, edits and deletes a round in place', :js do
    user = create(:user)
    application = create(:application, user:, title: 'Rails Engineer')
    create(:contact, user:, name: 'John Smith')
    sign_in user
    visit application_path(application)

    click_on 'Add round'
    expect(page.evaluate_script('document.activeElement.id')).to eq('interview_round_name')
    fill_in 'Name', with: 'Pairing'
    select 'Technical', from: 'Type'
    check 'John Smith'
    fill_in 'Or a new interviewer', with: 'Jane Doe'
    click_on 'Save'
    expect(page).to have_css('h3', text: 'Round 1 · Pairing')
    expect(page).to have_link('Jane Doe').and have_link('John Smith')
    expect(page).to have_current_path(application_path(application))

    click_on 'Edit Round 1 · Pairing'
    uncheck 'John Smith'
    select 'Passed', from: 'Outcome'
    click_on 'Save'
    expect(page).to have_css('.badge', text: 'Passed')
    expect(page).to have_no_link('John Smith')

    accept_confirm { click_on 'Delete Round 1 · Pairing' }
    expect(page).to have_text('No interview rounds yet.')
  end
end
