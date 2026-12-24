RSpec.describe 'Contacts' do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'requires sign-in' do
    delete session_path
    get contacts_path

    expect(response).to redirect_to(new_session_path)
  end

  it "lists only the user's contacts, with their companies" do
    3.times { create(:contact, :with_company, user:) }
    mine = create(:contact, user:, name: 'Mine')
    create(:contact, name: 'Theirs')

    get contacts_path

    expect(response.body).to include(mine.name, Company.last.name)
    expect(response.body).not_to include('Theirs')
  end

  it 'creates a contact linked to a company' do
    company = create(:company, user:)

    post contacts_path, params: { contact: { name: 'Jane', role: 'hr', company_id: company.id, linkedin_url: 'linkedin.com/in/jane' } }

    expect(response).to redirect_to(Contact.last)
    expect(Contact.last).to have_attributes(user_id: user.id, company_id: company.id, role: 'hr', linkedin_url: 'https://linkedin.com/in/jane')
  end

  it "refuses another user's company" do
    theirs = create(:company, name: 'Theirs')

    expect { post contacts_path, params: { contact: { name: 'Jane', company_id: theirs.id } } }.not_to change(Contact, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).not_to include('Theirs')

    get new_contact_path(company_id: theirs.id)
    expect(response.body).not_to include('Theirs')
  end

  it 'updates and deletes a contact' do
    contact = create(:contact, :with_company, user:)

    patch contact_path(contact), params: { contact: { name: 'New name', company_id: '' } }
    expect(response).to redirect_to(contact)
    expect(contact.reload).to have_attributes(name: 'New name', company_id: nil)

    expect { delete contact_path(contact) }.to change(Contact, :count).by(-1)
  end

  it "answers 404 for another user's contact" do
    contact = create(:contact, name: 'Theirs')

    [ -> { get contact_path(contact) }, -> { get edit_contact_path(contact) },
      -> { patch contact_path(contact), params: { contact: { name: 'Hacked' } } }, -> { delete contact_path(contact) } ].each do |request|
      request.call
      expect(response).to have_http_status(:not_found)
    end
    expect(contact.reload.name).to eq('Theirs')
  end

  describe 'malicious content' do
    include_context 'with malicious user content'

    let(:record) { create(:contact, user:, name: name_payload, notes: notes_payload) }

    it_behaves_like('a page that escapes user content') { let(:path) { contact_path(record) } }
    it_behaves_like('a page that escapes user content') { let(:path) { contacts_path } }
    it_behaves_like('a page that escapes user content') { let(:path) { edit_contact_path(record) } }
  end
end
