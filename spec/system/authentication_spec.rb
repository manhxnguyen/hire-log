RSpec.describe 'Authentication' do
  include ActiveJob::TestHelper

  it 'signs up, signs out and signs back in' do
    visit root_path
    expect(page).to have_css('h1', text: 'Sign in')

    click_on 'Create one'
    fill_in 'Email', with: 'jane@example.com'
    fill_in 'Password', with: 'correct-horse-battery'
    fill_in 'Password confirmation', with: 'correct-horse-battery'
    click_on 'Create account'

    expect(page).to have_text('Welcome to Hirelog!')
    expect(page).to have_css('h1', text: 'Dashboard')
    expect(page).to have_text('jane@example.com')

    click_on 'Sign out'
    expect(page).to have_text('You have been signed out.')

    fill_in 'Email', with: 'JANE@example.com'
    fill_in 'Password', with: 'correct-horse-battery'
    click_on 'Sign in'

    expect(page).to have_css('h1', text: 'Dashboard')
  end

  it 'resets a forgotten password from the emailed link' do
    create(:user, email_address: 'jane@example.com')

    visit new_session_path
    click_on 'Forgot your password?'
    fill_in 'Email', with: 'jane@example.com'
    perform_enqueued_jobs { click_on 'Send reset link' }
    expect(page).to have_text('If an account exists for that email')

    link = ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http://\S+/passwords/\S+/edit}]
    visit URI(link).request_uri
    fill_in 'Password', with: 'a-brand-new-password'
    fill_in 'Password confirmation', with: 'a-brand-new-password'
    click_on 'Save password'
    expect(page).to have_text('Your password has been reset.')

    fill_in 'Email', with: 'jane@example.com'
    fill_in 'Password', with: 'a-brand-new-password'
    click_on 'Sign in'
    expect(page).to have_css('h1', text: 'Dashboard')
  end

  it 'signs in with Google' do
    mock_google_auth(email: 'jane@gmail.com')

    visit new_session_path
    click_on 'Continue with Google'

    expect(page).to have_text('Signed in with Google.')
    expect(page).to have_css('h1', text: 'Dashboard')
    expect(page).to have_text('jane@gmail.com')
  end

  it 'saves the browser time zone on sign-up', :js do
    visit new_registration_path # start the browser before talking to it
    page.driver.browser.page.command('Emulation.setTimezoneOverride', timezoneId: 'Asia/Tokyo')
    visit new_registration_path
    fill_in 'Email', with: 'tokyo@example.com'
    fill_in 'Password', with: 'correct-horse-battery'
    fill_in 'Password confirmation', with: 'correct-horse-battery'
    click_on 'Create account'

    expect(page).to have_css('h1', text: 'Dashboard')
    expect(User.find_by(email_address: 'tokyo@example.com').time_zone).to eq('Asia/Tokyo')
  end
end
