RSpec.describe 'Settings' do
  let(:user) { create(:user, email_address: 'jane@example.com') }
  let(:key) { 'sk-ant-api03-secretvalue0123456789abcdWXYZ' }

  before { sign_in user }

  it 'updates the profile, appearance and Claude API key' do
    within('aside') { click_on 'Settings' }
    expect(page).to have_css('h1', text: 'Settings')

    fill_in 'Name', with: 'Jane Doe'
    select '(GMT+09:00) Osaka, Sapporo, Tokyo', from: 'Time zone'
    within(:xpath, '//form[contains(@action, "/settings/profile")]') { click_on 'Save' }
    expect(page).to have_text('Settings saved.')
    expect(page).to have_text('Jane Doe') # navbar shows the name now

    stub_anthropic_key_check(key:)
    fill_in 'Claude API key', with: key
    fill_in 'Daily extraction limit', with: '30'
    within(:xpath, '//form[contains(@action, "/settings/ai")]') { click_on 'Save' }
    expect(page).to have_text('Settings saved.')
    expect(page).to have_text('sk-ant-…WXYZ')
    expect(find_field('Replace key').value).to be_blank # the key is never sent back
    expect(page).to have_field('Daily extraction limit', with: '30')

    click_on 'Remove key'
    expect(page).to have_text('Your Claude API key was removed.')
    expect(page).to have_text('No key yet.')

    select 'Tiếng Việt', from: 'Language'
    within(:xpath, '//form[contains(@action, "/settings/appearance")]') { click_on 'Save' }
    expect(page).to have_css('h1', text: 'Cài đặt')
    expect(page).to have_text('Đã lưu cài đặt.')
  end

  it 'shows why a key was not saved' do
    stub_anthropic_key_check(status: 401)

    visit settings_path
    fill_in 'Claude API key', with: key
    within(:xpath, '//form[contains(@action, "/settings/ai")]') { click_on 'Save' }

    expect(page).to have_text('Claude API key was rejected by Anthropic.')
    expect(find_field('Claude API key').value).to be_blank # the key is never sent back
  end

  it 'shows errors on the screen, also for a form further down the page', :js do
    stub_anthropic_key_check(status: 401)

    visit settings_path
    fill_in 'Claude API key', with: key
    within(:xpath, '//form[contains(@action, "/settings/ai")]') { click_on 'Save' }

    expect(page).to have_text('Claude API key was rejected by Anthropic.')
    expect(page.evaluate_script('scrollY')).to eq(0)
  end
end
