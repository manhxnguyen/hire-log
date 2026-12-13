RSpec.describe 'Switching the UI language' do
  it 'switches between English and Vietnamese and remembers the choice' do
    sign_in create(:user)
    expect(page).to have_css('h1', text: 'Dashboard')

    click_on 'Tiếng Việt'
    expect(page).to have_css('h1', text: 'Tổng quan')
    expect(page).to have_css('html[lang="vi"]', visible: :all)

    visit root_path
    expect(page).to have_css('h1', text: 'Tổng quan')

    click_on 'English'
    expect(page).to have_css('h1', text: 'Dashboard')
  end
end
