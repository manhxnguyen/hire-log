RSpec.describe JobExtraction::JsonLd do
  let(:posting) { { '@context' => 'https://schema.org', '@type' => 'JobPosting', 'title' => 'Rails Engineer', 'hiringOrganization' => 'Acme' } }

  def read(*blocks)
    scripts = blocks.map { %(<script type="application/ld+json">#{it.is_a?(String) ? it : it.to_json}</script>) }
    described_class.call("<html><head>#{scripts.join}</head><body><p>Job</p></body></html>")
  end

  it 'reads every field' do
    data = read(posting.merge(
      'hiringOrganization' => { 'name' => 'Acme', 'sameAs' => 'https://acme.com' }, 'description' => '<p>We use <b>Rails</b></p>',
      'jobLocationType' => 'TELECOMMUTE', 'employmentType' => %w[FULL_TIME],
      'baseSalary' => { 'currency' => 'USD', 'value' => { 'minValue' => 100, 'maxValue' => 200, 'unitText' => 'HOUR' } }
    ))

    expect(data).to have_attributes(
      title: 'Rails Engineer', company_name: 'Acme', company_website: 'https://acme.com', description: 'We use **Rails**',
      location_type: 'remote', employment_type: 'full_time', salary_min: 100, salary_max: 200, salary_currency: 'USD', salary_period: 'hour'
    )
  end

  it 'finds the posting in lists, graphs, type lists and next to other data' do
    [ [ [ posting ] ], [ { '@graph' => [ { '@type' => 'WebSite' }, posting ] } ], [ posting.merge('@type' => %w[Thing JobPosting]) ],
      [ '{ broken', { '@type' => 'Organization' }, posting ], [ posting, posting ] ].each do |blocks|
      expect(read(*blocks)).to have_attributes(title: 'Rails Engineer', company_name: 'Acme')
    end
  end

  it 'accepts raw line breaks inside strings' do
    expect(read(%({"@type":"JobPosting","title":"Rails\nEngineer"}))&.title).to eq('Rails Engineer')
  end

  it 'reads a salary that is a single number' do
    [ { 'currency' => 'USD', 'value' => 90_000 }, { 'value' => { 'value' => '90000', 'currency' => 'USD' } } ].each do |base|
      expect(read(posting.merge('baseSalary' => base))).to have_attributes(salary_min: 90_000, salary_max: nil, salary_currency: 'USD')
    end
  end

  it 'gives nothing for no posting, several, or nonsense' do
    [ [], [ '' ], [ 'null' ], [ '42' ], [ { '@type' => 'Article' } ], [ posting, posting.merge('title' => 'Other') ], [ '[' * 200 ] ].each do |blocks|
      expect(read(*blocks)).to be_nil, "failed for #{blocks}"
    end
    expect(described_class.call('<div>' * 5000)).to be_nil
    expect(read(posting.merge('hiringOrganization' => [ 1 ], 'baseSalary' => 'a lot', 'employmentType' => { 'a' => 1 }, 'title' => nil)))
      .to have_attributes(title: nil, company_name: nil, salary_min: nil, employment_type: nil)
  end
end
