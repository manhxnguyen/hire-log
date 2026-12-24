RSpec.describe 'Registrations' do
  let(:valid_params) do
    { user: { email_address: 'new.user@example.com', password: 'correct-horse-battery', password_confirmation: 'correct-horse-battery' } }
  end

  describe 'GET /registration/new' do
    it 'shows the sign-up form' do
      get new_registration_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Create your account')
    end

    it 'sends signed-in users to the dashboard' do
      sign_in create(:user)

      get new_registration_path

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'POST /registration' do
    it 'creates the user, signs them in and opens the dashboard' do
      expect { post registration_path, params: valid_params }
        .to change(User, :count).by(1).and change(Session, :count).by(1)

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include('Welcome to Hirelog!')
      expect(User.last.email_address).to eq('new.user@example.com')
    end

    it 'stores the browser time zone and the language chosen before signing up' do
      patch locale_path, params: { locale: 'vi' }

      post registration_path, params: valid_params.merge(time_zone: 'Asia/Ho_Chi_Minh')

      expect(User.last).to have_attributes(time_zone: 'Asia/Ho_Chi_Minh', locale: 'vi')
    end

    it 'ignores an invalid time zone instead of blocking the sign-up' do
      expect { post registration_path, params: valid_params.merge(time_zone: '<script>') }.to change(User, :count).by(1)

      expect(User.last.time_zone).to eq('Etc/UTC')
    end

    it 'sets an HttpOnly, SameSite=Lax session cookie' do
      post registration_path, params: valid_params

      cookie = Array(response.headers['Set-Cookie']).flat_map { it.split("\n") }.find { |c| c.start_with?('session_id=') }
      expect(cookie).to match(/httponly/i)
      expect(cookie).to match(/samesite=lax/i)
    end

    it 'rejects a short password and shows the error' do
      params = valid_params.deep_merge(user: { password: 'short', password_confirmation: 'short' })

      expect { post registration_path, params: }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Password is too short')
    end

    it 'rejects a password confirmation that does not match' do
      params = valid_params.deep_merge(user: { password_confirmation: 'something-else-entirely' })

      expect { post registration_path, params: }.not_to change(User, :count)
      expect(response.body).to include("Password confirmation doesn&#39;t match")
    end

    it 'rejects an email that is already registered (any case)' do
      create(:user, email_address: 'new.user@example.com')
      params = valid_params.deep_merge(user: { email_address: 'NEW.USER@example.com' })

      expect { post registration_path, params: }.not_to change(User, :count)
      expect(response.body).to include('Email has already been taken')
    end

    it 'escapes HTML in the submitted email' do
      params = valid_params.deep_merge(user: { email_address: '<script>alert(1)</script>' })

      post registration_path, params: params

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).not_to include('<script>alert(1)</script>')
      expect(response.body).to include('&lt;script&gt;alert(1)&lt;/script&gt;')
    end

    it 'ignores attributes that are not permitted' do
      post registration_path, params: valid_params.deep_merge(user: { id: 999, created_at: 1.year.ago })

      expect(User.last.id).not_to eq(999)
      expect(User.last.created_at).to be > 1.minute.ago
    end

    it 'returns 400 when the user params are missing' do
      post registration_path, params: { email_address: 'x@example.com' }

      expect(response).to have_http_status(:bad_request)
    end

    it 'rate limits sign-up attempts' do
      10.times { post registration_path, params: { user: { email_address: 'bad' } } }

      post registration_path, params: valid_params

      expect(response).to redirect_to(new_registration_path)
      expect(flash[:alert]).to eq('Too many attempts. Please try again in a few minutes.')
      expect(User.count).to eq(0)
    end
  end
end
