RSpec.describe JobExtraction::JobData do
  def build(**) = described_class.build(**)

  it 'maps the words sites use to our values' do
    { 'FULL_TIME' => 'full_time', 'FullTime' => 'full_time', 'Regular Full Time (Salary)' => 'full_time', 'CONTRACTOR' => 'contract',
      'Contract-to-Hire' => 'contract_to_hire', 'temp to perm' => 'contract_to_hire', %w[OTHER FULL_TIME] => 'full_time', 'Intern' => nil, 42 => nil }
      .each { |word, value| expect(build(employment_type: word).employment_type).to eq(value), "failed for #{word}" }

    { 'TELECOMMUTE' => 'remote', 'Remote' => 'remote', 'Hybrid (Travel-Required)' => 'hybrid', 'on-site' => 'onsite', 'OnSite' => 'onsite',
      'In office' => 'onsite', 'unspecified' => nil, nil => nil }
      .each { |word, value| expect(build(location_type: word).location_type).to eq(value), "failed for #{word}" }
  end

  describe 'salary' do
    def salary(**) = build(salary: { ** }).to_h.values_at(:salary_min, :salary_max, :salary_currency, :salary_period)

    it 'reads numbers and strings' do
      expect(salary(min: 100_000, max: '150,000.50', currency: 'usd', period: 'YEAR')).to eq([ 100_000, BigDecimal('150000.5'), 'USD', 'year' ])
      expect(salary(min: 50, currency: 'EUR', period: 'per-hour-wage')).to eq([ 50, nil, 'EUR', 'hour' ])
      expect(salary(min: 200, max: 100)).to eq([ 100, 200, nil, nil ])
    end

    it 'gives nothing rather than something wrong' do
      [ { min: 500, period: 'DAY' }, { min: 0, max: 0 }, { min: -5 }, { min: 'competitive' }, { min: '1e99999' }, { min: Float::INFINITY },
        { min: [ 1 ] }, { currency: 'USD', period: 'YEAR' } ].each { expect(salary(**it)).to eq([ nil ] * 4), "failed for #{it}" }
      expect(salary(min: 5, currency: 'US Dollars')).to eq([ 5, nil, nil, nil ])
    end
  end

  it 'cleans and limits text' do
    data = build(title: " R&amp;D\u0000\n Engineer\u202E ", company_name: 'a' * 300, description: "<p>#{'a' * 200_000}</p>")

    expect(data).to have_attributes(title: 'R&D Engineer', company_name: 'a' * 200)
    expect(data.description.length).to eq(100_000)
    expect(build(title: { 'a' => 1 }, company_name: 5, description: [])).to have_attributes(title: nil, company_name: nil, description: nil)
  end

  it "only takes the company's own website" do
    { 'https://acme.com' => 'https://acme.com', %w[https://www.linkedin.com/company/acme https://acme.com] => nil, 'https://jobs.lever.co/acme' => nil,
      'https://notlinkedin.com' => 'https://notlinkedin.com', 'javascript:alert(1)' => nil, 'http://127.0.0.1' => nil, {} => nil }
      .each { |url, website| expect(build(company_website: url).company_website).to eq(website), "failed for #{url}" }
  end
end
