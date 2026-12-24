RSpec.describe 'Companies' do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'requires sign-in' do
    delete session_path
    get companies_path

    expect(response).to redirect_to(new_session_path)
  end

  describe 'GET /companies' do
    it "lists only the user's companies" do
      create(:company, user:, name: 'Mine')
      create(:company, name: 'Theirs')

      get companies_path

      expect(response.body).to include('Mine')
      expect(response.body).not_to include('Theirs')
    end

    it 'paginates by 25 and keeps the search in the links' do
      26.times { |n| create(:company, user:, name: format('Acme %02d', n)) }

      get companies_path, params: { q: 'acme' }
      expect(response.body).to include('1–25 of 26', 'q=acme', 'page=2')
      expect(response.body).not_to include('Acme 25')

      get companies_path, params: { q: 'acme', page: 2 }
      expect(response.body).to include('Acme 25')
    end

    it 'survives odd page and search params' do
      create(:company, user:)

      [ { page: '-1' }, { page: '99999' }, { page: 'abc' }, { q: { a: 1 } }, { q: "' OR 1=1 --" } ].each do |params|
        get(companies_path, params:)
        expect(response).to have_http_status(:ok), "failed for #{params}"
      end
    end
  end

  describe 'POST /companies' do
    it 'creates a company for the signed-in user, whatever user_id is sent' do
      post companies_path, params: { company: { name: 'Acme', website: 'acme.com', rating: 4, company_type: 'direct', user_id: create(:user).id } }

      company = Company.last
      expect(response).to redirect_to(company)
      expect(company).to have_attributes(user_id: user.id, website: 'https://acme.com', rating: 4)
    end

    it 'shows the errors' do
      post companies_path, params: { company: { name: '', website: 'javascript:alert(1)' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Name can&#39;t be blank', 'Website is not a valid web address')
    end
  end

  it 'updates a company' do
    company = create(:company, user:)

    patch company_path(company), params: { company: { name: 'New name' } }

    expect(response).to redirect_to(company)
    expect(company.reload.name).to eq('New name')
  end

  it 'deletes a company' do
    company = create(:company, user:)

    expect { delete company_path(company) }.to change(Company, :count).by(-1)
    expect(response).to redirect_to(companies_path)
  end

  it "answers 404 for another user's company" do
    company = create(:company, name: 'Theirs')

    [ -> { get company_path(company) }, -> { get edit_company_path(company) },
      -> { patch company_path(company), params: { company: { name: 'Hacked' } } }, -> { delete company_path(company) } ].each do |request|
      request.call
      expect(response).to have_http_status(:not_found)
    end
    expect(company.reload.name).to eq('Theirs')
  end

  describe 'malicious content' do
    include_context 'with malicious user content'

    let(:record) { create(:company, user:, name: name_payload, notes: notes_payload) }

    it_behaves_like('a page that escapes user content') { let(:path) { company_path(record) } }
    it_behaves_like('a page that escapes user content') { let(:path) { companies_path } }
    it_behaves_like('a page that escapes user content') { let(:path) { edit_company_path(record) } }
  end
end
