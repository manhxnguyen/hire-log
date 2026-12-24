# The files in spec/fixtures/job_pages are real answers of these job boards (December 2026) with
# shortened texts.
RSpec.describe JobExtraction::Adapters do
  let(:json) { { 'Content-Type' => 'application/json' } }

  def fixture(name) = file_fixture_path.join(name).read

  def file_fixture_path = Rails.root.join('spec/fixtures/job_pages')

  def match?(adapter, url) = adapter.match?(URI(url))

  def outcome(adapter, url)
    adapter.call(URI(url))
  rescue SafeFetcher::Error => error
    error.reason
  end

  describe JobExtraction::Adapters::Greenhouse do
    let(:url) { 'https://job-boards.greenhouse.io/anthropic/jobs/4461450008' }
    let(:api) { 'https://boards-api.greenhouse.io/v1/boards/anthropic/jobs/4461450008?pay_transparency=true' }

    it 'knows its job URLs' do
      [ url, 'https://boards.greenhouse.io/acme/jobs/1?gh_src=x', 'https://job-boards.eu.greenhouse.io/acme/jobs/1',
        'https://boards.greenhouse.io/embed/job_app?for=acme&token=1' ].each { expect(match?(described_class, it)).to be(true), it }
      [ 'https://job-boards.greenhouse.io/acme', 'https://greenhouse.io/acme/jobs/1', 'https://evil.com/acme/jobs/1',
        'https://boards.greenhouse.io/embed/job_app?for=../x&token=1' ].each { expect(match?(described_class, it)).to be(false), it }
    end

    it 'reads a job' do
      stub_page(api, body: fixture('greenhouse.json'), headers: json)

      expect(outcome(described_class, url)).to have_attributes(
        title: 'Account Executive, AI Native', company_name: 'Anthropic', location_type: 'onsite', employment_type: nil, source: 'company_site',
        salary_min: 222_800, salary_max: 290_000, salary_currency: 'USD', salary_period: 'year',
        description: "## **About Anthropic**\n\nWe build reliable AI systems.\n\n## About the role\n\n- Close deals\n- Travel often"
      )
    end

    it 'takes "remote" from the place only when it is clear, and joins ranges of one currency' do
      job = JSON.parse(fixture('greenhouse.json')).merge('metadata' => nil)
      range = job['pay_input_ranges'].first
      read = lambda do |**changes|
        stub_page(api, body: job.merge(changes.stringify_keys).to_json, headers: json)
        outcome(described_class, url)
      end

      expect(read.(location: { name: 'Remote - US' }).location_type).to eq('remote')
      expect(read.(location: { name: 'Remote-Friendly | Seattle' }).location_type).to be_nil
      expect(read.(pay_input_ranges: [ range, range.merge('min_cents' => 100_000) ])).to have_attributes(salary_min: 1000, salary_max: 290_000)
      expect(read.(pay_input_ranges: [ range, range.merge('currency_type' => 'EUR') ]).salary_min).to be_nil
    end
  end

  describe JobExtraction::Adapters::Lever do
    let(:url) { 'https://jobs.lever.co/leverdemo/ad208490-4052-4f91-a57e-433f2d1e484b' }
    let(:api) { 'https://api.lever.co/v0/postings/leverdemo/ad208490-4052-4f91-a57e-433f2d1e484b' }

    before do
      stub_page(api, body: fixture('lever.json'), headers: json)
      stub_page(url, body: fixture('lever.html'))
    end

    it 'knows its job URLs' do
      expect(match?(described_class, "#{url}/apply")).to be(true)
      expect(match?(described_class, url.sub('lever', 'eu.lever'))).to be(true)
      expect(match?(described_class, 'https://jobs.lever.co/leverdemo')).to be(false)
    end

    it 'reads a job, with the company from its page' do
      expect(outcome(described_class, "#{url}/apply")).to have_attributes(
        title: 'Customer Success Manager', company_name: 'Lever Demo 2', location_type: 'hybrid', employment_type: 'full_time',
        salary_min: 85_000, salary_max: 175_000, salary_currency: 'USD', salary_period: 'year', source: 'company_site',
        description: "Join a tight-knit team.\n\n### Skill Set:\n\n- 3+ years of experience\n- Ruby\n\nApply today!"
      )
    end

    it 'names the company after its address when the page does not help' do
      stub_page(url, status: 500)

      expect(outcome(described_class, url).company_name).to eq('Leverdemo')
    end

    it 'uses the European API for European jobs' do
      request = stub_page(api.sub('api.', 'api.eu.'), body: fixture('lever.json'), headers: json)
      stub_page(url.sub('jobs.', 'jobs.eu.'), body: fixture('lever.html'))

      outcome(described_class, url.sub('jobs.', 'jobs.eu.'))
      expect(request).to have_been_requested
    end
  end

  describe JobExtraction::Adapters::Ashby do
    let(:url) { 'https://jobs.ashbyhq.com/ramp/3ff6def4-63a5-4b36-b762-6e13c6f7f0c7' }

    it 'reads a job, telling hybrid from remote' do
      stub_page(url, body: fixture('ashby.html'))

      expect(match?(described_class, url)).to be(true)
      expect(match?(described_class, 'https://jobs.ashbyhq.com/ramp')).to be(false)
      expect(outcome(described_class, "#{url}/application")).to have_attributes(
        title: 'Field and Events Marketing Manager, Canada', company_name: 'Ramp', company_website: 'https://ramp.com', location_type: 'hybrid',
        employment_type: 'full_time', salary_min: 161_000, salary_max: 272_000, salary_currency: 'CAD', salary_period: 'year',
        description: "## About Ramp\n\nWe save companies **time**.\n\n- Plan events"
      )
    end

    it 'falls back to the JSON-LD workplace' do
      stub_page(url, body: fixture('ashby.html').sub('"workplaceType":"Hybrid",', ''))

      expect(outcome(described_class, url).location_type).to eq('remote')
    end
  end

  it 'reports jobs that are gone, retries trouble, and steps aside for anything unexpected' do
    { JobExtraction::Adapters::Greenhouse => [ 'https://boards.greenhouse.io/acme/jobs/1', 'https://boards-api.greenhouse.io/v1/boards/acme/jobs/1?pay_transparency=true' ],
      JobExtraction::Adapters::Lever => %w[https://jobs.lever.co/acme/ad208490-4052-4f91-a57e-433f2d1e484b https://api.lever.co/v0/postings/acme/ad208490-4052-4f91-a57e-433f2d1e484b],
      JobExtraction::Adapters::Ashby => %w[https://jobs.ashbyhq.com/acme/ad208490-4052-4f91-a57e-433f2d1e484b] * 2 }.each do |adapter, (url, source)|
      headers = adapter == JobExtraction::Adapters::Ashby ? {} : json
      { 404 => 'not_found', 429 => 'unreachable', 503 => 'unreachable', 403 => nil }.each do |status, reason|
        stub_page(source, status:, headers:)
        expect(outcome(adapter, url)).to eq(reason), "#{adapter} #{status}"
      end
      [ '{ broken', '[]', '{}' ].each do |body|
        stub_page(source, body:, headers:)
        expect(outcome(adapter, url)).to be_nil, "#{adapter} #{body}"
      end
    end
  end
end
