RSpec.describe 'Switching the theme', :js do
  def html_theme
    page.evaluate_script('document.documentElement.dataset.theme')
  end

  def wait_for_saved_theme(user, theme)
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep 0.05 until user.reload.theme == theme
    end
  end

  it 'applies light, dark and system themes and keeps the choice after a reload' do
    sign_in create(:user)
    expect(html_theme).to be_nil

    find('[aria-label="Change theme"]').click
    click_on 'Dark'
    expect(html_theme).to eq('dark')
    expect(page).to have_css('button[data-theme-theme-param="dark"][aria-pressed="true"]', visible: :all)

    visit root_path
    expect(html_theme).to eq('dark')

    find('[aria-label="Change theme"]').click
    click_on 'Light'
    expect(html_theme).to eq('light')

    find('[aria-label="Change theme"]').click
    click_on 'System'
    expect(html_theme).to be_nil
  end

  it 'saves the theme on the account so it follows the user to another browser' do
    user = create(:user)
    sign_in user

    find('[aria-label="Change theme"]').click
    click_on 'Dark'
    wait_for_saved_theme(user, 'dark')

    # A browser with nothing in localStorage still gets the saved theme, before first paint.
    page.execute_script('localStorage.clear()')
    visit root_path
    expect(html_theme).to eq('dark')
  end
end
