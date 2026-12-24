RSpec.describe 'Password reset' do
  include ActiveJob::TestHelper

  let!(:user) { create(:user, email_address: 'jane@example.com') }

  describe 'POST /passwords' do
    it 'emails reset instructions to a registered address' do
      expect { post passwords_path, params: { email_address: 'jane@example.com' } }
        .to have_enqueued_mail(PasswordsMailer, :reset)

      expect(response).to redirect_to(new_session_path)
    end

    it 'shows the same message for an unknown address (no account enumeration)' do
      expect { post passwords_path, params: { email_address: 'nobody@example.com' } }
        .not_to have_enqueued_mail(PasswordsMailer, :reset)

      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq('If an account exists for that email, we have sent instructions to reset the password.')
    end

    it 'sends the email in the language of the request' do
      patch locale_path, params: { locale: 'vi' }

      perform_enqueued_jobs { post passwords_path, params: { email_address: 'jane@example.com' } }

      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to eq([ 'jane@example.com' ])
      expect(mail.subject).to eq('Đặt lại mật khẩu Hirelog')
    end

    it 'rate limits reset requests' do
      10.times { post passwords_path, params: { email_address: 'nobody@example.com' } }

      post passwords_path, params: { email_address: 'jane@example.com' }

      expect(response).to redirect_to(new_password_path)
      expect(flash[:alert]).to eq('Too many attempts. Please try again in a few minutes.')
    end
  end

  describe 'GET /passwords/:token/edit' do
    it 'shows the form for a valid token' do
      get edit_password_path(user.password_reset_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Choose a new password')
    end

    it 'rejects an invalid token' do
      get edit_password_path('not-a-real-token')

      expect(response).to redirect_to(new_password_path)
      expect(flash[:alert]).to eq('This reset link is invalid or has expired. Please request a new one.')
    end
  end

  describe 'PUT /passwords/:token' do
    let(:token) { user.password_reset_token }

    it 'changes the password and signs out every session' do
      sign_in user

      put password_path(token), params: { password: 'brand-new-password', password_confirmation: 'brand-new-password' }

      expect(response).to redirect_to(new_session_path)
      expect(user.sessions.count).to eq(0)
      expect(User.authenticate_by(email_address: 'jane@example.com', password: 'brand-new-password')).to eq(user)
    end

    it 'remembers that a user who came from Google has a password now' do
      user = create(:user, password_set: false)
      password = 'new-long-password'

      put password_path(user.password_reset_token), params: { password:, password_confirmation: password }

      expect(User.find(user.id)).to be_password_set
    end

    it 'shows validation errors for a short password' do
      put password_path(token), params: { password: 'short', password_confirmation: 'short' }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Password is too short')
    end

    it 'shows an error when the password is blank' do
      put password_path(token), params: { password: '', password_confirmation: '' }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Password can&#39;t be blank")
    end

    it 'shows an error when the confirmation does not match' do
      put password_path(token), params: { password: 'brand-new-password', password_confirmation: 'different-password' }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Password confirmation doesn&#39;t match")
    end

    it 'cannot reuse a token after the password changed' do
      put password_path(token), params: { password: 'brand-new-password', password_confirmation: 'brand-new-password' }

      get edit_password_path(token)

      expect(response).to redirect_to(new_password_path)
    end
  end
end
