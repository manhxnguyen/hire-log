RSpec.describe 'Account', :js do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  before do
    create(:application, user:)
    sign_in user
    visit settings_path
  end

  it 'exports all data' do
    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    click_on 'Export all my data'
    expect(page).to have_text('Preparing ZIP…')

    2.times { perform_enqueued_jobs } # the export, then the refresh of the page

    expect(page).to have_link('Download ZIP (1 application)')
  end

  it 'deletes the account after a password and a confirmation' do
    find('summary', text: 'Delete account').click
    fill_in 'Your password', with: 'wrong-password'
    accept_confirm { click_on 'Delete my account' }
    expect(page).to have_css('#account_error [role=alert]', text: 'That is not your password.')
    in_view = page.evaluate_script("(({ top, bottom }) => top >= 0 && bottom <= innerHeight)(document.querySelector('#account_error').getBoundingClientRect())")
    expect(in_view).to be(true)

    fill_in 'Your password', with: 'correct-horse-battery'
    accept_confirm { click_on 'Delete my account' }

    expect(page).to have_text('Your account is closed.')
    perform_enqueued_jobs
    expect(User.exists?(user.id)).to be(false)
  end
end
