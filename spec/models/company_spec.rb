RSpec.describe Company do
  subject { build(:company) }

  describe 'associations' do
    it { should belong_to(:user) }
    it { should have_many(:contacts).dependent(:nullify) }

    it 'keeps its contacts, unlinked, when deleted' do
      contact = create(:contact, :with_company)

      described_class.find(contact.company_id).destroy!

      expect(Contact.where(id: contact.id).pluck(:company_id)).to eq([ nil ])
    end
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(200) }
    it { should validate_length_of(:location).is_at_most(200) }
    it { should validate_length_of(:notes).is_at_most(20_000) }
    it { should validate_numericality_of(:rating).only_integer.is_in(1..5).allow_nil }

    it 'rejects unknown types and unsafe websites' do
      expect(build(:company, company_type: 'cartel')).not_to be_valid
      expect(build(:company, website: 'javascript:alert(1)')).not_to be_valid
    end

    it 'treats the same name with another legal form as a duplicate, per user' do
      existing = create(:company, name: 'Acme, Inc.')
      duplicate = build(:company, user: existing.user, name: 'ACME LLC')

      expect(duplicate).not_to be_valid
      expect(duplicate.errors.of_kind?(:name, :taken)).to be(true)
      expect(build(:company, name: 'Acme')).to be_valid # another user
    end
  end

  describe '.normalize_name' do
    {
      '  Acme,  Inc. ' => 'acme', 'Acme L.L.C.' => 'acme', 'ACME Co., Ltd.' => 'acme', "Macy's" => 'macys',
      'Johnson & Johnson' => 'johnson & johnson', 'Vitamin C' => 'vitamin c', 'Công ty Việt' => 'công ty việt', 'Inc.' => 'inc'
    }.each do |name, normalized|
      it "turns #{name.inspect} into #{normalized.inspect}" do
        expect(described_class.normalize_name(name)).to eq(normalized)
      end
    end
  end

  it 'derives the domain from the website' do
    expect(create(:company, website: 'www.Acme.com/jobs')).to have_attributes(website: 'https://www.Acme.com/jobs', domain: 'acme.com')
  end

  describe '.search' do
    it 'matches part of the name and treats wildcards as text' do
      acme = create(:company, name: 'Acme')
      percent = create(:company, name: '100% Remote')

      expect(described_class.search('CM')).to contain_exactly(acme)
      expect(described_class.search('%')).to contain_exactly(percent)
      expect(described_class.search("' OR 1=1 --")).to be_empty
      expect(described_class.search('')).to contain_exactly(acme, percent)
    end
  end
end
