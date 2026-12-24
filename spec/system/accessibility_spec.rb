RSpec.describe 'Keyboard use', :js do
  let(:user) { create(:user) }

  def focused = page.evaluate_script('document.activeElement.id')

  def press(*keys) = page.driver.browser.keyboard.type(*keys)

  it 'skips the navigation' do
    sign_in user
    visit applications_path

    press(:Tab)
    expect(page).to have_css('a:focus', text: 'Skip to content')
    press(:Enter)

    expect(page).to have_css('main:focus')
  end

  it 'opens the menu on a small screen' do
    sign_in user
    page.current_window.resize_to(390, 844)
    visit applications_path
    expect(page).to have_no_css('aside nav')

    2.times { press(:Tab) }
    expect(focused).to eq('app-drawer')
    press(:Space)

    expect(page).to have_css('aside nav')
  ensure
    page.current_window.resize_to(1400, 900)
  end

  it 'moves a Kanban card with its status menu and stays on it' do
    application = create(:application, user:, title: 'Rails Engineer', status: 'applied')
    sign_in user
    visit kanban_path
    page.execute_script("document.getElementById('status_application_#{application.id}').focus()")

    press('Offer')

    expect(page).to have_css('#column_offer li', text: 'Rails Engineer')
    expect(focused).to eq("status_application_#{application.id}")
  end
end
