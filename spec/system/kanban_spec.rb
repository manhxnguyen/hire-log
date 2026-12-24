RSpec.describe 'Kanban board', :js do
  let(:user) { create(:user) }

  it 'moves a card with its status menu, also one that was loaded later' do
    stub_const('Applications::Board::PAGE_SIZE', 1)
    travel_to(1.hour.ago) { create(:application, user:, title: 'Second', status: 'applied') }
    create(:application, user:, title: 'First', status: 'applied')
    sign_in user
    click_on 'Kanban', match: :first
    expect(page).to have_css('#column_applied li', count: 1)

    click_on 'Load more'
    expect(page).to have_css('#column_applied li', count: 2)
    select 'Interviewing', from: 'Status of Second'

    expect(page).to have_text('Moved “Second” to Interviewing.')
    expect(page).to have_css('#column_interviewing li', text: 'Second')
    expect(page).to have_css('#column_applied li', count: 1)
    expect(page).to have_css('#column_applied h2', text: '1')
  end

  it 'keeps the cards that were loaded later when the board refreshes' do
    stub_const('Applications::Board::PAGE_SIZE', 1)
    %w[First Second Third].each_with_index { |title, i| travel_to(i.hours.ago) { create(:application, user:, title:, status: 'applied') } }
    sign_in user
    visit kanban_path
    click_on 'Load more'
    expect(page).to have_css('#column_applied li', text: 'Second')

    select 'Offer', from: 'Status of First'

    expect(page).to have_css('#column_offer li', text: 'First')
    expect(page).to have_css('#column_applied li', text: 'Third')
    expect(page).to have_css('#column_applied li', count: 2)
  end

  it 'opens the closed column and keeps it open while moving cards' do
    create(:application, user:, title: 'Silence', status: 'ghosted')
    create(:application, user:, title: 'Offer', status: 'offer')
    sign_in user
    visit kanban_path
    click_on 'Show closed'
    expect(page).to have_css('#column_closed li', text: 'Silence')

    select 'Rejected', from: 'Status of Offer'

    expect(page).to have_css('#column_closed li[id^=card]', count: 2)
    click_on 'Offer'
    expect(page).to have_css('h1', text: 'Offer')
  end

  describe 'dragging' do
    let!(:application) { create(:application, user:, title: 'Rails Engineer', status: 'applied') }

    before do
      sign_in user
      visit kanban_path
      expect(page).to have_css('#kanban')
      page.driver.browser.network.wait_idle! # SortableJS is loaded on demand
    end

    def center(selector)
      page.evaluate_script(<<~JS, selector)
        (([selector]) => {
          const element = document.querySelector(selector)
          element.scrollIntoView({ block: 'nearest', inline: 'nearest' })
          const { x, y, width, height } = element.getBoundingClientRect()
          return [x + width / 2, y + height / 2]
        })([arguments[0]])
      JS
    end

    # Holds the card over a column; the caller lets go.
    def drag(card, column)
      mouse = page.driver.browser.mouse
      x, y = center("##{dom_id(card)}")
      mouse.move(x:, y: y - 30).down
      x, y = center("#column_#{column}")
      mouse.move(x: x - 10, y:, steps: 10).move(x:, y:, steps: 5)
      yield if block_given?
      mouse.up
    end

    def dom_id(card) = "card_application_#{card.id}"

    def history = StatusChange.where(application:).order(:id).pluck(:to_status)

    it 'moves a card to another column' do
      drag(application, 'interviewing')

      expect(page).to have_text('Moved “Rails Engineer” to Interviewing.')
      expect(page).to have_css('#column_interviewing li', text: 'Rails Engineer')
      expect(page).to have_css('#column_interviewing h2', text: '1')
      expect(page).to have_no_css('#column_applied li')
      expect(history).to eq(%w[applied interviewing])
    end

    it 'asks how it ended when dropped on the folded closed column' do
      drag(application, 'closed')
      expect(page).to have_css('dialog[open]', text: 'How did it end?')
      expect(history).to eq(%w[applied])
      click_on 'Cancel'

      expect(page).to have_no_css('dialog[open]')
      expect(page).to have_css('#column_applied li', text: 'Rails Engineer')

      drag(application, 'closed')
      within('dialog') { click_on 'Rejected' }

      expect(page).to have_text('Moved “Rails Engineer” to Rejected.')
      expect(page).to have_css('#column_closed', text: 'Rejected: 1')
      expect(page).to have_no_css('#column_applied li')
      expect(history).to eq(%w[applied rejected])
    end

    it 'puts the card back when dropped in its own column or when the server can not be reached' do
      drag(application, 'applied')
      expect(page).to have_css('#column_applied li', text: 'Rails Engineer')

      page.driver.browser.network.blacklist = [ %r{/status} ]
      drag(application, 'offer')

      expect(page).to have_text('The card could not be moved.')
      expect(page).to have_css('#column_applied li', text: 'Rails Engineer')
      expect(page).to have_select('Status of Rails Engineer', selected: 'Applied')
      expect(history).to eq(%w[applied])
    end
  end
end
