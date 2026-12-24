RSpec.describe 'Kanban board' do
  let(:user) { create(:user) }

  before { sign_in user }

  def add(title, status = 'applied', **attributes) = create(:application, user:, title:, status:, **attributes)

  def html = Nokogiri::HTML5(response.body)

  # Titles of the cards in a column, from top to bottom.
  def cards(column) = html.css("#column_#{column} li[id^=card] > a:first-child").map(&:text)

  def count(column) = html.at_css("#column_#{column} h2 .badge").text

  it 'requires sign-in' do
    delete session_path
    get kanban_path

    expect(response).to redirect_to(new_session_path)
  end

  it "shows the user's applications by status, newest activity first" do
    company = create(:company, user:, name: 'Acme')
    travel_to(2.hours.ago) { add('Older') }
    add('Newer', company:, location_type: 'remote', extraction_status: 'needs_review')
    add('Dream', 'wishlist')
    create(:application, title: 'Theirs', status: 'applied')

    get kanban_path

    expect(html.css('[id^=column_] h2').map { it.text.squish }).to eq([ 'Wishlist 1', 'Applied 2', 'Screening 0', 'Interviewing 0', 'Offer 0', 'Accepted 0', 'Closed 0' ])
    expect(cards('applied')).to eq(%w[Newer Older])
    expect(cards('wishlist')).to eq(%w[Dream])
    expect(html.at_css('#column_applied li').text).to include('Acme', 'Remote', 'Needs manual import')
  end

  it 'keeps closed applications folded until asked' do
    { 'No' => 'rejected', 'Silence' => 'ghosted', 'Quiet' => 'ghosted' }.each { |title, status| add(title, status) }

    get kanban_path
    expect(count('closed')).to eq('3')
    expect(html.at_css('#column_closed ul').text.squish).to include('Rejected: 1', 'Ghosted: 2')
    expect(cards('closed')).to be_empty

    get html.at_css('#toggle_closed')['href']
    expect(cards('closed')).to match_array(%w[No Silence Quiet])
    expect(html.at_css('#toggle_closed')['href']).to eq(kanban_path)
  end

  it 'uses the filters of the table, with the same 30 days by default' do
    add('Recent', location_type: 'remote')
    add('Old', applied_at: 40.days.ago)
    add('Office', location_type: 'onsite')

    get kanban_path
    expect(cards('applied')).to match_array(%w[Recent Office])

    get kanban_path(location_type: 'remote', closed: 'open')
    expect(cards('applied')).to eq(%w[Recent])
    expect(html.at_css("nav.join a[href*='/applications']")['href']).to eq(applications_path(location_type: 'remote'))
    expect(html.at_css('#application_filter')['action']).to eq(kanban_path)
    expect(html.at_css('#application_filter input[name=closed]')['value']).to eq('open')
  end

  it 'tells an empty account from filters that match nothing' do
    get kanban_path
    expect(response.body).to include('No applications yet')

    add('Old', applied_at: 1.year.ago)
    get kanban_path
    expect(response.body).to include('No applications match these filters.')
  end

  describe 'long columns' do
    before { stub_const('Applications::Board::PAGE_SIZE', 2) }

    it 'loads more cards of one column, with the filters' do
      5.times { |i| travel_to(i.hours.ago) { add("Job #{i}", location_type: 'remote') } }
      add('Office', location_type: 'onsite')

      get kanban_path(location_type: 'remote')
      expect(cards('applied')).to eq([ 'Job 0', 'Job 1' ])
      expect(count('applied')).to eq('5')

      pages = Array.new(2) do
        get html.at_css('turbo-frame a[data-turbo-frame]')['href']
        html.css('li[id^=card] > a:first-child').map(&:text)
      end
      expect(pages).to eq([ [ 'Job 2', 'Job 3' ], [ 'Job 4' ] ])
      expect(html.at_css('turbo-frame a[data-turbo-frame]')).to be_nil
    end

    it 'fills the closed column across its statuses' do
      { 'A' => 'rejected', 'B' => 'ghosted', 'C' => 'withdrawn' }.each_with_index { |(title, status), i| travel_to(i.hours.ago) { add(title, status) } }

      get kanban_path(closed: 'open')
      expect(cards('closed')).to eq(%w[A B])
      get html.at_css('#column_closed turbo-frame a')['href']
      expect(html.css('li[id^=card] > a:first-child').map(&:text)).to eq(%w[C])
    end

    it 'handles odd addresses' do
      get kanban_column_path('nope')
      expect(response).to have_http_status(:not_found)

      [ '-1', '999999999999', 'x', [ '1' ] ].each do |page|
        get kanban_column_path('applied', page:)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  it 'needs the same number of queries for one card as for many' do
    queries = lambda do
      total = 0
      ActiveSupport::Notifications.subscribed(->(*, payload) { total += 1 unless payload[:name] == 'SCHEMA' }, 'sql.active_record') { get kanban_path }
      total
    end
    add('First', company: create(:company, user:))
    queries.call
    one = queries.call
    Applications::Board::COLUMNS.values.flatten.each { |status| add(status, status, company: create(:company, user:)) }

    expect(queries.call).to eq(one)
  end

  describe 'changing the status of a card' do
    let(:application) { add('Rails Engineer', 'wishlist') }

    def move(status, to: application, **) = patch(application_status_path(to), params: { application: { status: } }, **)

    it 'moves it, writes the history and returns to the same board' do
      move('applied', headers: { 'Referer' => kanban_url(range: 'all') })

      expect(response).to redirect_to(kanban_path(range: 'all'))
      expect(flash[:notice]).to eq('Moved “Rails Engineer” to Applied.')
      expect(Application.find(application.id)).to have_attributes(status: 'applied', applied_at: Date.current)
      expect(StatusChange.where(application:).order(:id).pluck(:from_status, :to_status)).to eq([ [ nil, 'wishlist' ], %w[wishlist applied] ])
    end

    it 'never leaves the site' do
      move('applied', headers: { 'Referer' => 'https://evil.example/' })

      expect(response).to redirect_to(kanban_path)
    end

    it 'refuses an unknown status' do
      move('promoted')

      expect(flash[:alert]).to include('Status')
      expect(Application.where(id: application.id).pick(:status)).to eq('wishlist')
    end

    it "does not touch another user's application, or other fields" do
      theirs = create(:application)
      move('offer', to: theirs)
      expect(response).to have_http_status(:not_found)
      expect(Application.where(id: theirs.id).pick(:status)).to eq('wishlist')

      patch application_status_path(application), params: { application: { status: 'offer', title: 'Hacked' } }
      expect(Application.where(id: application.id).pick(:title, :status)).to eq([ 'Rails Engineer', 'offer' ])
    end
  end
end
