RSpec.describe 'Locales' do
  before { sign_in create(:user) }

  describe 'PATCH /locale' do
    it 'stores an available locale and redirects back' do
      patch locale_path, params: { locale: 'vi' }, headers: { 'HTTP_REFERER' => root_url }

      expect(response).to redirect_to(root_url)
      follow_redirect!
      expect(response.body).to include('<html lang="vi">')
    end

    it 'redirects to the dashboard when there is no referer' do
      patch locale_path, params: { locale: 'en' }

      expect(response).to redirect_to(root_path)
    end

    it 'ignores locales that are not available' do
      patch locale_path, params: { locale: 'fr' }
      get root_path

      expect(response.body).to include('<html lang="en">')
    end

    it 'ignores injected values' do
      patch locale_path, params: { locale: '<script>alert(1)</script>' }
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<html lang="en">')
      expect(response.body).not_to include('<script>alert(1)</script>')
    end
  end

  describe 'locale detection' do
    it 'uses the browser Accept-Language when nothing is chosen' do
      get root_path, headers: { 'HTTP_ACCEPT_LANGUAGE' => 'vi-VN,vi;q=0.9,en;q=0.8' }

      expect(response.body).to include('<html lang="vi">')
      expect(response.body).to include(I18n.t('dashboard.show.title', locale: :vi))
    end

    it 'skips unsupported browser languages and falls back to English' do
      get root_path, headers: { 'HTTP_ACCEPT_LANGUAGE' => 'fr-FR,de;q=0.8' }

      expect(response.body).to include('<html lang="en">')
    end

    it 'handles a malformed Accept-Language header' do
      get root_path, headers: { 'HTTP_ACCEPT_LANGUAGE' => ';;;,,=q' }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<html lang="en">')
    end

    it 'prefers the chosen locale over the browser language' do
      patch locale_path, params: { locale: 'en' }
      get root_path, headers: { 'HTTP_ACCEPT_LANGUAGE' => 'vi' }

      expect(response.body).to include('<html lang="en">')
    end
  end
end
