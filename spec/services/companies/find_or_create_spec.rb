RSpec.describe Companies::FindOrCreate do
  let(:user) { create(:user) }

  def call(name:, website: nil) = described_class.call(user:, name:, website:)

  it 'creates a company when nothing matches' do
    expect { call(name: 'Acme, Inc.', website: 'https://www.acme.com/jobs') }.to change(Company.for_user(user), :count).by(1)
    expect(Company.last).to have_attributes(name: 'Acme, Inc.', normalized_name: 'acme', domain: 'acme.com')
  end

  it 'matches by website domain first' do
    by_domain = create(:company, user:, name: 'Acme Holdings', website: 'https://acme.com')
    create(:company, user:, name: 'Acme')

    expect(call(name: 'Acme', website: 'https://www.acme.com/careers')).to eq(by_domain)
  end

  it 'then matches by normalized name' do
    company = create(:company, user:, name: 'Acme')

    expect(call(name: 'ACME LLC', website: 'https://acme.example')).to eq(company)
  end

  it "never returns another user's company" do
    other = create(:company, name: 'Acme', website: 'https://acme.com')

    expect(call(name: 'Acme', website: 'https://acme.com')).not_to eq(other)
  end

  it 'drops an unsafe website instead of failing' do
    expect(call(name: 'Acme', website: 'javascript:alert(1)')).to have_attributes(persisted?: true, website: nil)
  end

  it 'returns nil without a name or a match' do
    expect(call(name: ' ', website: 'https://acme.com')).to be_nil
  end

  it 'returns the winner when another process creates the company at the same moment' do
    winner = nil
    # Runs after our validation passed and before our INSERT, like a concurrent job would.
    allow(Company).to receive(:transaction).and_wrap_original do |original, **options, &block|
      if options[:requires_new] && winner.nil?
        winner = create(:company, user:, name: 'Acme')
        raise ActiveRecord::RecordNotUnique
      end
      original.call(**options, &block)
    end

    expect(call(name: 'Acme')).to eq(winner)
  end
end
