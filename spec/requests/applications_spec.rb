RSpec.describe 'Applications' do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'requires sign-in' do
    delete session_path
    get applications_path

    expect(response).to redirect_to(new_session_path)
  end

  describe 'GET /applications' do
    it "lists only the user's applications, latest activity first" do
      travel_to(1.day.ago) { create(:application, :with_company, user:, title: 'Older job') }
      create(:application, :with_company, user:, title: 'Newer job')
      create(:application, title: 'Their job')

      get applications_path

      expect(response.body).to match(/Newer job.*Older job/m)
      expect(response.body).not_to include('Their job')
    end

    it 'paginates by 25' do
      26.times { create(:application, user:) }

      get applications_path
      expect(response.body).to include('1–25 of 26')
    end
  end

  describe 'POST /applications' do
    it 'creates an application, ignoring attributes the form does not have' do
      other = create(:user)
      post applications_path, params: { application: {
        title: 'Dev', company_name: 'Acme', status: 'applied', salary_min: '100000', salary_currency: 'usd', source_url: 'jobs.example.com/1',
        user_id: other.id, extraction_status: 'done', normalized_url: 'https://x.example', user_edited_fields: [ 'x' ]
      } }

      application = Application.last
      expect(response).to redirect_to(application)
      expect(application).to have_attributes(
        user_id: user.id, status: 'applied', applied_at: Date.current, salary_currency: 'USD', source_url: 'https://jobs.example.com/1',
        extraction_status: nil, normalized_url: nil
      )
      expect(application.user_edited_fields).to match_array(%w[title company_id salary_min salary_currency])
    end

    it 'shows the errors and keeps what was typed' do
      post applications_path, params: { application: { title: '', company_name: 'Acme', source_url: 'javascript:alert(1)' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Job title can&#39;t be blank', 'Job URL is not a valid web address', 'value="Acme"')
    end
  end

  it 'prefills the company from the company page, but only an own company' do
    get new_application_path(company_id: create(:company, user:, name: 'Mine').id)
    expect(Nokogiri::HTML5(response.body).at_css('#application_company_name')['value']).to eq('Mine')

    get new_application_path(company_id: create(:company, name: 'Theirs').id)
    expect(response.body).not_to include('Theirs')
  end

  it 'shows the application on its page and on the company page' do
    application = create(:application, :with_company, user:, salary_min: 100_000, salary_max: 120_000.5, salary_currency: 'USD', salary_period: 'year')

    get application_path(application)
    expect(response.body).to include(application.title, 'USD 100,000 – 120,000.5 / year', 'Status history')

    get company_path(application.company_id)
    expect(response.body).to include(application.title)
  end

  it 'updates an application' do
    application = create(:application, :with_company, user:)
    get edit_application_path(application)
    expect(response).to have_http_status(:ok)

    patch application_path(application), params: { application: { status: 'offer' } }

    expect(response).to redirect_to(application)
    expect(application.reload.status).to eq('offer')
  end

  it 'deletes an application' do
    application = create(:application, user:)

    expect { delete application_path(application) }.to change(Application, :count).by(-1)
    expect(response).to redirect_to(applications_path)
  end

  it "answers 404 for another user's application" do
    application = create(:application, title: 'Theirs')

    [ -> { get application_path(application) }, -> { get edit_application_path(application) },
      -> { patch application_path(application), params: { application: { title: 'Hacked' } } }, -> { delete application_path(application) },
      -> { post application_contacts_path(application), params: { application_contact: { role: 'hr', name: 'Jane' } } } ].each do |request|
      request.call
      expect(response).to have_http_status(:not_found)
    end
    expect(application.reload.title).to eq('Theirs')
    expect(Contact.count).to eq(0)
  end

  describe 'linked contacts' do
    let(:application) { create(:application, :with_company, user:) }

    def link(**params) = post(application_contacts_path(application), params: { application_contact: params })

    it 'links an existing contact, once per role' do
      contact = create(:contact, user:)

      expect { link(role: 'referrer', contact_id: contact.id) }.to change(ApplicationContact, :count).by(1)
      expect(response).to redirect_to(application)

      expect { link(role: 'referrer', contact_id: contact.id) }.not_to change(ApplicationContact, :count)
      expect(response).to have_http_status(:unprocessable_content)

      expect { link(role: 'hr', contact_id: contact.id) }.to change(ApplicationContact, :count).by(1)
    end

    it 'creates a new contact at the same company' do
      link(role: 'hr', contact_id: '', name: 'Jane Doe')

      expect(Contact.last).to have_attributes(name: 'Jane Doe', role: 'hr', user_id: user.id, company_id: application.company_id)
      expect(ApplicationContact.last.contact_id).to eq(Contact.last.id)
    end

    it "refuses another user's contact, bad roles and empty forms without leaving anything behind" do
      theirs = create(:contact, name: 'Theirs')

      [ { role: 'hr', contact_id: theirs.id }, { role: 'boss', name: 'Jane' }, { role: 'hr', name: '' }, { role: 'hr', name: 'a' * 201 }, { name: 'Jane' } ].each do |params|
        expect { link(**params) }.to not_change(Contact, :count).and(not_change(ApplicationContact, :count))
        expect(response).to have_http_status(:unprocessable_content), "failed for #{params}"
        expect(response.body).not_to include('Theirs')
      end
    end

    it 'unlinks a contact without deleting it, and never through another application' do
      link = create(:application_contact, application:)
      theirs = create(:application_contact)

      delete application_contact_path(application, theirs)
      expect(response).to have_http_status(:not_found)

      expect { delete application_contact_path(application, link) }
        .to change(ApplicationContact, :count).by(-1).and(not_change(Contact, :count))
    end
  end

  describe 'malicious content' do
    include_context 'with malicious user content'

    let(:record) { create(:application, user:, title: name_payload, notes: notes_payload, description: notes_payload) }

    it_behaves_like('a page that escapes user content') { let(:path) { application_path(record) } }
    it_behaves_like('a page that escapes user content') { let(:path) { applications_path } }
    it_behaves_like('a page that escapes user content') { let(:path) { edit_application_path(record) } }
  end
end
