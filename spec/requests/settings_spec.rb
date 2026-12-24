RSpec.describe 'Settings' do
  let(:user) { create(:user, email_address: 'jane@example.com') }
  let(:key) { 'sk-ant-api03-secretvalue0123456789abcdWXYZ' }

  before { sign_in user }

  describe 'GET /settings' do
    it 'requires sign-in' do
      delete session_path
      get settings_path

      expect(response).to redirect_to(new_session_path)
    end

    it 'shows the sections' do
      get settings_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Profile', 'Appearance', 'Claude API', 'No key yet.', 'Your data and account')
    end
  end

  describe 'PATCH /settings/profile' do
    it 'saves the name and time zone' do
      patch settings_profile_path, params: { user: { name: 'Jane Doe', time_zone: 'Asia/Tokyo' } }

      expect(response).to redirect_to(settings_path)
      expect(user.reload).to have_attributes(name: 'Jane Doe', time_zone: 'Asia/Tokyo')
    end

    it 'rejects an unknown time zone' do
      patch settings_profile_path, params: { user: { time_zone: 'Mars/Olympus' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Time zone is not included in the list')
    end

    it 'escapes HTML in the name' do
      patch settings_profile_path, params: { user: { name: '<img src=x onerror=alert(1)>' } }
      get settings_path

      expect(response.body).not_to include('<img src=x onerror=alert(1)>')
      expect(response.body).to include('&lt;img src=x onerror=alert(1)&gt;')
    end

    it 'only changes the signed-in user, whatever ids are sent' do
      other = create(:user)

      patch settings_profile_path, params: { id: other.id, user: { id: other.id, name: 'Hacked', email_address: 'x@example.com' } }

      expect(other.reload.name).to be_nil
      expect(user.reload).to have_attributes(name: 'Hacked', email_address: 'jane@example.com')
    end
  end

  describe 'PATCH /settings/appearance' do
    it 'saves the language and theme and applies them' do
      patch settings_appearance_path, params: { user: { locale: 'vi', theme: 'dark' } }
      follow_redirect!

      expect(user.reload).to have_attributes(locale: 'vi', theme: 'dark')
      expect(response.body).to include('<html lang="vi" data-user-theme="dark" data-theme="dark">')
      expect(response.body).to include('Đã lưu cài đặt.')
    end

    it 'goes back to the browser language when set to automatic' do
      user.update!(locale: 'vi')

      patch settings_appearance_path, params: { user: { locale: '' } }
      get root_path, headers: { 'HTTP_ACCEPT_LANGUAGE' => 'en-US' }

      expect(user.reload.locale).to be_nil
      expect(response.body).to include('<html lang="en"')
    end

    it 'saves the theme from the navbar switcher (JSON)' do
      patch settings_appearance_path, params: { user: { theme: 'light' } }, as: :json

      expect(response).to have_http_status(:no_content)
      expect(user.reload.theme).to eq('light')
    end

    it 'rejects unknown values' do
      patch settings_appearance_path, params: { user: { theme: 'neon', locale: 'fr' } }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload).to have_attributes(theme: 'system', locale: nil)
    end
  end

  describe 'saved language' do
    it 'follows the user to a new session' do
      patch locale_path, params: { locale: 'vi' }
      delete session_path
      patch locale_path, params: { locale: 'en' } # someone else used this browser

      sign_in user
      follow_redirect!

      expect(user.reload.locale).to eq('vi')
      expect(response.body).to include('<html lang="vi"')
    end
  end

  describe 'PATCH /settings/ai' do
    it 'saves a valid key encrypted and only ever shows it masked' do
      stub_anthropic_key_check(key:)

      patch settings_ai_path, params: { user: { anthropic_api_key: key, llm_daily_limit: '25' } }
      follow_redirect!

      expect(user.reload).to have_attributes(anthropic_api_key: key, llm_daily_limit: 25)
      expect(response.body).to include('sk-ant-…WXYZ')
      expect(response.body).not_to include(key)
    end

    it 'keeps the key out of the logs' do
      stub_anthropic_key_check(key:)
      log = StringIO.new
      logger = ActiveSupport::Logger.new(log)
      Rails.logger.broadcast_to(logger)

      patch settings_ai_path, params: { user: { anthropic_api_key: key } }

      expect(log.string).to include('Settings::AiController#update')
      expect(log.string).not_to include(key)
      expect(log.string).not_to include(key.last(20))
    ensure
      Rails.logger.stop_broadcasting_to(logger)
    end

    it 'shows an error and stores nothing when Anthropic rejects the key' do
      stub_anthropic_key_check(status: 401)

      patch settings_ai_path, params: { user: { anthropic_api_key: key } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Claude API key was rejected by Anthropic.')
      expect(response.body).not_to include(key)
      expect(user.reload.anthropic_api_key).to be_nil
    end

    it 'rejects a daily limit above 1000' do
      patch settings_ai_path, params: { user: { llm_daily_limit: '1001' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.llm_daily_limit).to eq(50)
    end

    it 'shows the verification time in the user time zone' do
      user.update!(time_zone: 'Asia/Tokyo', anthropic_api_key: key, api_key_validated_at: Time.utc(2026, 1, 1, 0, 0))

      get settings_path

      expect(response.body).to include('Verified January 01, 2026 09:00')
    end

    it 'says when the saved key stopped working' do
      user.update!(anthropic_api_key: key, api_key_validated_at: nil)

      get settings_path

      expect(response.body).to include('Anthropic no longer accepts this key')
    end

    it 'shows the usage of the last 7 days, by day of the user' do
      user.update!(time_zone: 'Asia/Tokyo', llm_daily_limit: 20) # midnight is 15:00 UTC
      now = Time.utc(2026, 12, 24, 16, 0)
      { now => 1000, now - 30.minutes => 500, now - 2.hours => 70, now - 6.days => 8, now - 7.days => 9 }.each do |created_at, input_tokens|
        create(:llm_usage, user:, created_at:, input_tokens:, output_tokens: 1)
      end
      create(:llm_usage, user:, created_at: now, success: false, input_tokens: 0)
      create(:llm_usage, created_at: now)

      travel_to(now) { get settings_path }

      usage = Nokogiri::HTML5(response.body).at_css('#llm_usage')
      expect(usage.at_css('strong').text).to eq('2 / 20')
      expect(usage.css('tbody tr').map { |row| row.css('td').map(&:text) }).to eq([ %w[2 1,500 2], %w[1 70 1], %w[1 8 1] ])
    end

    it 'rate limits key checks' do
      10.times { patch settings_ai_path, params: { user: { anthropic_api_key: 'bad' } } }

      patch settings_ai_path, params: { user: { anthropic_api_key: key } }

      expect(response).to redirect_to(settings_path)
      expect(flash[:alert]).to eq('Too many attempts. Please try again in a few minutes.')
    end
  end

  describe 'DELETE /settings/api_key' do
    it 'removes the key' do
      user.update!(anthropic_api_key: key, api_key_validated_at: Time.current)

      delete settings_api_key_path

      expect(response).to redirect_to(settings_path)
      expect(user.reload).to have_attributes(anthropic_api_key: nil, api_key_validated_at: nil)
    end
  end
end
