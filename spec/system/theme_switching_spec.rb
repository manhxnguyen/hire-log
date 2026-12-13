RSpec.describe 'Switching the theme', :js do
  def html_theme
    page.evaluate_script('document.documentElement.dataset.theme')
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
end
