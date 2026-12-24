RSpec.describe Contact do
  subject { build(:contact) }

  it { should belong_to(:user) }
  it { should belong_to(:company).optional }
  it { should validate_presence_of(:name) }
  it { should validate_length_of(:name).is_at_most(200) }
  it { should validate_length_of(:notes).is_at_most(20_000) }

  it 'rejects unknown roles, malformed emails and links outside LinkedIn' do
    expect(build(:contact, role: 'boss')).not_to be_valid
    expect(build(:contact, email: 'not-an-email')).not_to be_valid
    expect(build(:contact, linkedin_url: 'https://evil.example/in/jane')).not_to be_valid
    expect(build(:contact, email: '', linkedin_url: 'linkedin.com/in/jane')).to be_valid
  end

  it "cannot be linked to another user's company" do
    contact = build(:contact, company: create(:company))

    expect(contact).not_to be_valid
    expect(contact.errors.of_kind?(:company_id, :invalid)).to be(true)
  end

  it 'searches by name or email' do
    jane = create(:contact, name: 'Jane Doe', email: 'jane@acme.example')
    create(:contact, name: 'Bob')

    expect(described_class.search('doe')).to contain_exactly(jane)
    expect(described_class.search('acme')).to contain_exactly(jane)
  end
end
