RSpec.describe 'Sessions' do
  let!(:user) { create(:user, email_address: 'jane@example.com') }

  describe 'GET /session/new' do
    it 'shows the sign-in form' do
      get new_session_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Sign in')
    end
  end

  describe 'POST /session' do
    it 'signs in with the right credentials' do
      expect { sign_in user }.to change(user.sessions, :count).by(1)

      expect(response).to redirect_to(root_url)
      follow_redirect!
      expect(response.body).to include('jane@example.com')
    end

    it 'returns to the page that required sign-in' do
      get root_path
      expect(response).to redirect_to(new_session_path)

      sign_in user

      expect(response).to redirect_to(root_url)
    end

    it 'rejects a wrong password with a generic message' do
      expect { sign_in user, password: 'wrong-password-123' }.not_to change(Session, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Incorrect email or password.')
    end

    it 'gives the same message for an unknown email (no account enumeration)' do
      post session_path, params: { email_address: 'nobody@example.com', password: 'whatever-123456' }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Incorrect email or password.')
    end

    it 'keeps the chosen language after signing in' do
      patch locale_path, params: { locale: 'vi' }

      sign_in user
      follow_redirect!

      expect(response.body).to include('<html lang="vi">')
    end

    it 'rate limits sign-in attempts' do
      10.times { sign_in user, password: 'wrong-password-123' }

      sign_in user

      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq('Too many sign-in attempts. Please try again in a few minutes.')
    end
  end

  describe 'DELETE /session' do
    it 'signs out and blocks the dashboard again' do
      sign_in user

      expect { delete session_path }.to change(Session, :count).by(-1)
      expect(response).to redirect_to(new_session_path)

      get root_path
      expect(response).to redirect_to(new_session_path)
    end

    it 'requires authentication' do
      delete session_path

      expect(response).to redirect_to(new_session_path)
    end
  end
end
