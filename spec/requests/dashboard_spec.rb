RSpec.describe 'Dashboard' do
  describe 'GET /' do
    it 'requires sign-in' do
      get root_path

      expect(response).to redirect_to(new_session_path)
    end

    it 'shows the dashboard to a signed-in user' do
      sign_in create(:user, email_address: 'jane@example.com')

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Dashboard')
      expect(response.body).to include('jane@example.com')
    end

    it 'rejects a forged session cookie' do
      cookies[:session_id] = '1'

      get root_path

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe 'numbers' do
    let(:user) { create(:user, time_zone: 'Asia/Ho_Chi_Minh') }

    before { sign_in user }

    def html = Nokogiri::HTML5(response.body)

    def text(selector) = html.at_css(selector).text.squish

    it 'welcomes new users with the import form and a hint about the API key' do
      get root_path

      expect(html.at_css('#dashboard_import')).to be_present
      expect(html.at_css('#api_key_hint a')['href']).to eq(settings_path)
      expect(html.at_css('#numbers')).to be_nil
    end

    it 'has no hint for users with a key' do
      user.update!(**attributes_for(:user, :with_api_key).slice(:anthropic_api_key, :api_key_validated_at))
      get root_path

      expect(html.at_css('#api_key_hint')).to be_nil
    end

    it 'shows the numbers, with a dash when there were no interviews' do
      create(:application, user:, status: 'offer', applied_at: 1.year.ago)
      create(:application, title: 'Theirs')

      get root_path

      expect(text('#stat_total')).to include('1')
      expect(text('#stat_offers')).to include('1')
      expect(text('#stat_success_rate')).to include('—', 'No interviews yet')
    end

    it 'links every status to the same applications in the list' do
      create(:application, user:, title: 'Old offer', status: 'offer', applied_at: 1.year.ago)
      create(:application, user:, title: 'New offer', status: 'offer')

      { {} => 2, { range: '30d' } => 1, { range: 'nonsense', from: [ 'x' ], q: 'zzz' } => 1 }.each do |params, count|
        get root_path(params)
        link = html.css('#by_status a').find { it.text.include?('Offer') }
        expect(link.text.squish).to eq("Offer #{count}")
        get link['href']
        expect(html.css('tbody tr').size).to eq(count)
      end
    end

    it "lists upcoming interviews in the user's time zone, with user text escaped" do
      application = create(:application, user:, title: '<b>Ruby</b>', status: 'interviewing', company: create(:company, user:, name: 'Acme'))
      travel_to Time.utc(2026, 3, 2, 12)
      2.times do |i|
        round = create(:interview_round, application:, name: "Pairing #{i}", scheduled_at: Time.utc(2026, 3, 3, 20 + i))
        create(:interview_round_contact, interview_round: round, contact: create(:contact, user:, name: "Jane #{i}"))
      end

      get root_path

      expect(text('#upcoming')).to include('March 04, 2026 03:00', '<b>Ruby</b>', 'Acme · Round 1 · Pairing 0 · Technical', 'Interviewers: Jane 0')
    end
  end
end
