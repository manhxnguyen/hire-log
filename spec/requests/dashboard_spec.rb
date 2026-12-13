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
end
