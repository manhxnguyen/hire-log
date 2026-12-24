RSpec.describe UnreadableDetector do
  let(:url) { 'https://acme.com/jobs/1' }
  let(:job) { 'We need a Rails engineer. ' * 30 }

  def reason(text: job, status: 200, headers: {}, final_url: url, asked: url)
    described_class.call(url: asked, text:, response: SafeFetcher::Response.new(url: final_url, status:, headers:, body: ''))
  end

  it 'accepts a normal job page' do
    expect(reason).to be_nil
  end

  it 'reads the status first' do
    { 401 => 'blocked', 403 => 'blocked', 429 => 'blocked', 451 => 'blocked', 999 => 'blocked', 404 => 'not_found', 410 => 'not_found' }
      .each { |status, expected| expect(reason(status:)).to eq(expected) }
  end

  it 'recognizes bot walls and login pages' do
    expect(reason(headers: { 'cf-mitigated' => 'challenge' })).to eq('blocked')
    expect(reason(text: 'Please complete the CAPTCHA to continue')).to eq('blocked')
    expect(reason(text: "Verify you are human. #{job}")).to eq('blocked')
    expect(reason(final_url: 'https://www.linkedin.com/authwall?session=1')).to eq('blocked')
    expect(reason(asked: 'https://acme.com/login/jobs', final_url: 'https://acme.com/login/jobs')).to be_nil
  end

  it 'recognizes pages that need JavaScript' do
    expect(reason(text: '')).to eq('needs_javascript')
    expect(reason(text: 'a' * 499)).to eq('needs_javascript')
    expect(reason(text: 'a' * 500)).to be_nil
    expect(reason(text: "Please enable JavaScript. #{job}")).to eq('needs_javascript')
  end

  it 'does not mistake a long job about captchas for a wall' do
    expect(reason(text: "Build our captcha without JavaScript. #{job * 3}")).to be_nil
  end
end
