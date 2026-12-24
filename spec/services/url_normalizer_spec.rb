RSpec.describe UrlNormalizer do
  {
    'https://jobs.lever.co/acme/42' => 'https://jobs.lever.co/acme/42',
    'http://WWW.Jobs.Lever.co:80/acme/42/' => 'https://jobs.lever.co/acme/42',
    'https://acme.com' => 'https://acme.com',
    'https://acme.com:8443/jobs' => 'https://acme.com:8443/jobs',
    'https://acme.com/Jobs/AbC' => 'https://acme.com/Jobs/AbC',
    'https://acme.com/jobs?utm_source=x&UTM_Medium=y&gh_src=z&ref=a&trackingId=b&fbclid=c' => 'https://acme.com/jobs',
    'https://jobs.lever.co/acme/42?lever-source[]=LinkedIn' => 'https://jobs.lever.co/acme/42',
    'https://jobs.lever.co/acme/42?lever-source=LinkedIn' => 'https://jobs.lever.co/acme/42',
    'https://acme.com/jobs?b=2&gh_jid=42&&a=1&flag' => 'https://acme.com/jobs?a=1&b=2&flag&gh_jid=42',
    'https://acme.com/jobs?q=%zz' => nil,
    'https://acme.com/jobs?q=%FF%2F' => 'https://acme.com/jobs?q=%FF%2F',
    'https://acme.com/jobs#apply' => 'https://acme.com/jobs',
    'https://acme.com/careers#/jobs/42' => 'https://acme.com/careers#/jobs/42',
    'https://www.linkedin.com/jobs/view/4012345678/?refId=abc&trk=x' => 'https://linkedin.com/jobs/view/4012345678',
    'https://vn.linkedin.com/jobs/view/rails-engineer-3-at-acme-4012345678' => 'https://linkedin.com/jobs/view/4012345678',
    'https://www.linkedin.com/jobs/collections/recommended/?currentJobId=4012345678' => 'https://linkedin.com/jobs/view/4012345678',
    'https://www.linkedin.com/company/acme/' => 'https://linkedin.com/company/acme',
    'https://notlinkedin.com/jobs/view/42?currentJobId=1' => 'https://notlinkedin.com/jobs/view/42?currentJobId=1',
    'javascript:alert(1)' => nil,
    'https://user:pass@acme.com' => nil,
    '' => nil,
    nil => nil
  }.each do |url, normalized|
    it "turns #{url.inspect} into #{normalized.inspect}" do
      expect(described_class.call(url)).to eq(normalized)
    end
  end
end
