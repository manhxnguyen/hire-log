RSpec.describe 'Google sign-in' do
  def sign_in_with_google
    post '/auth/google_oauth2'
    follow_redirect! # OmniAuth test mode redirects straight to the callback
  end

  it 'creates an account and signs in on the first visit' do
    mock_google_auth(email: 'jane@gmail.com')

    expect { sign_in_with_google }.to change(User, :count).by(1).and change(Session, :count).by(1)

    expect(response).to redirect_to(root_url)
    follow_redirect!
    expect(response.body).to include('Signed in with Google.')
    expect(response.body).to include('jane@gmail.com')
  end

  it 'uses the browser time zone sent with the Google button for a new account' do
    mock_google_auth(email: 'jane@gmail.com')

    post '/auth/google_oauth2', params: { time_zone: 'Asia/Ho_Chi_Minh' }
    follow_redirect!

    expect(User.last.time_zone).to eq('Asia/Ho_Chi_Minh')
  end

  it 'signs in the same user next time' do
    mock_google_auth(uid: 'g-1')
    sign_in_with_google
    delete session_path

    expect { sign_in_with_google }.not_to change(User, :count)
    expect(response).to redirect_to(root_url)
  end

  it 'links Google to an existing email account' do
    user = create(:user, email_address: 'jane@gmail.com')
    mock_google_auth(email: 'jane@gmail.com')

    expect { sign_in_with_google }.not_to change(User, :count)

    expect(Identity.where(user:).pluck(:provider)).to eq([ 'google_oauth2' ])
    expect(response).to redirect_to(root_url)
  end

  it 'refuses an unverified Google email' do
    mock_google_auth(email_verified: false)

    expect { sign_in_with_google }.not_to change(User, :count)

    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to start_with('We could not sign you in with Google.')
  end

  it 'shows a translated message when Google sign-in fails' do
    mock_google_failure

    sign_in_with_google
    expect(response).to redirect_to(%r{/auth/failure\?message=invalid_credentials})
    follow_redirect!

    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq('Google sign-in was cancelled or failed. Please try again.')
  end

  it 'never echoes the failure message from the query string' do
    get '/auth/failure', params: { message: '<script>alert(1)</script>' }
    follow_redirect!

    expect(response.body).not_to include('<script>alert(1)</script>')
  end

  it 'keeps the chosen language through the Google round trip' do
    patch locale_path, params: { locale: 'vi' }
    mock_google_auth

    sign_in_with_google
    follow_redirect!

    expect(response.body).to include('Đã đăng nhập bằng Google.')
  end

  describe 'CSRF protection (CVE-2015-9284)' do
    it 'does not start the OAuth flow on GET' do
      get '/auth/google_oauth2'

      expect(response).to have_http_status(:not_found)
    end

    it 'rejects a POST without a valid authenticity token' do
      ActionController::Base.allow_forgery_protection = true
      mock_google_auth

      expect { post '/auth/google_oauth2' }.not_to change(User, :count)
      expect(response).to redirect_to(%r{/auth/failure\?message=})
    ensure
      ActionController::Base.allow_forgery_protection = false
    end
  end

  it 'lets the sign-in page form post to Google' do
    get new_session_path

    expect(response.headers['Content-Security-Policy']).to include("form-action 'self' https://accounts.google.com")
    expect(response.body).to include('Continue with Google')
  end
end
