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

    it 'searches from every page and shows where the words were found' do
      create(:application, user:, title: 'Old one', applied_at: 1.year.ago, description: 'We use <b>Rails</b> & <script>alert(1)</script> Hotwire')
      create(:application, user:, title: 'Other')
      get companies_path(q: 'acme')
      form = Nokogiri::HTML5(response.body).at_css('form#search')
      expect(form['action']).to eq(applications_path)
      expect(form.at_css('input[name=q]')['value']).to be_nil

      get applications_path(q: 'hotwire')
      html = Nokogiri::HTML5(response.body)
      expect(html.at_css('#search_q')['value']).to eq('hotwire')
      expect(html.css('tbody tr').size).to eq(1)
      expect(html.at_css('tbody mark').text).to eq('Hotwire')
      expect(html.at_css('tbody p').text).to include('Rails')
      expect(html.css('tbody script, tbody b')).to be_empty
    end

    it 'keeps the search while filtering, sorting and switching to the board, until it is cleared' do
      create(:application, user:, title: 'Rails', status: 'offer')

      get applications_path(q: 'rails', status: %w[offer])
      html = Nokogiri::HTML5(response.body)
      expect(html.at_css('#application_filter input[name=q]')['value']).to eq('rails')
      expect(html.at_css('th a')['href']).to include('q=rails')
      expect(html.at_css('#search_summary a')['href']).to eq(applications_path(status: %w[offer]))

      get html.at_css("nav.join a[href^='/kanban']")['href']
      expect(Nokogiri::HTML5(response.body).css('#column_offer li').size).to eq(1)
      get kanban_path(q: 'nothing')
      expect(response.body).to include('No applications match these filters.')
    end

    it 'escapes the search text' do
      get applications_path(q: '"><script>alert(1)</script>')
      expect(response.body).not_to include('<script>alert(1)')
    end

    it 'paginates by 25, keeping the filters in the links' do
      26.times { create(:application, user:, status: 'offer') }

      get applications_path, params: { status: %w[offer], sort: 'title' }
      expect(response.body).to include('1–25 of 26')

      next_page = Nokogiri::HTML5(response.body).at_css('a[rel=next]')['href']
      expect(Rack::Utils.parse_nested_query(URI(next_page).query)).to eq('status' => %w[offer], 'sort' => 'title', 'page' => '2')
    end

    it 'reverses the active column and keeps the filters in the sort links' do
      create(:application, user:, status: 'offer')

      get applications_path, params: { status: %w[offer], sort: 'title' }

      header = Nokogiri::HTML5(response.body).at_css('th[aria-sort]')
      expect(header['aria-sort']).to eq('ascending')
      expect(Rack::Utils.parse_nested_query(URI(header.at_css('a')['href']).query))
        .to eq('status' => %w[offer], 'sort' => 'title', 'direction' => 'desc')
    end

    it 'tells an empty account from filters that match nothing' do
      get applications_path
      expect(response.body).to include('No applications yet')

      create(:application, user:, applied_at: 1.year.ago)
      get applications_path
      expect(response.body).to include('No applications match these filters.', 'Show all applications')
    end

    it 'offers the manual import filter only when something needs it' do
      create(:application, user:)
      get applications_path
      expect(response.body).not_to include('Needs manual import')

      create(:application, user:, extraction_status: 'needs_review')
      get applications_path
      expect(response.body).to include('Needs manual import')
    end

    it 'ignores hostile filter params' do
      create(:application, user:, title: 'Still here')

      get applications_path, params: { sort: "title'; DROP TABLE applications--", range: '<script>alert(1)</script>', status: { a: 1 } }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Still here')
      expect(response.body).not_to include('<script>alert(1)')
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
        extraction_status: nil, normalized_url: 'https://jobs.example.com/1'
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
