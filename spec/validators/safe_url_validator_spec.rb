RSpec.describe SafeUrlValidator do
  describe '.safe?' do
    it 'accepts absolute http(s) URLs' do
      [ 'https://example.com', 'http://www.example.com/jobs?id=1#top', 'https://EXAMPLE.co.uk:8443/a' ].each do |url|
        expect(described_class.safe?(url)).to be(true), "expected #{url} to be safe"
      end
    end

    it 'rejects other schemes, bad hosts, credentials and control characters' do
      [
        'javascript:alert(1)', 'JavaScript:alert(1)', 'data:text/html,<script>1</script>', 'ftp://example.com',
        'file:///etc/passwd', '//example.com', 'example.com', 'https://', 'https://localhost', 'http://127.0.0.1',
        'https://user:pass@example.com', "https://example.com/\njavascript:alert(1)", 'https://exa mple.com', '', nil
      ].each do |url|
        expect(described_class.safe?(url)).to be(false), "expected #{url.inspect} to be unsafe"
      end
    end

    it 'rejects URLs longer than 2,048 characters' do
      base = 'https://example.com/'

      expect(described_class.safe?(base + ('a' * (2048 - base.length)))).to be(true)
      expect(described_class.safe?(base + ('a' * (2049 - base.length)))).to be(false)
    end

    it 'can be limited to a site and its subdomains' do
      hosts = %w[linkedin.com]

      expect(described_class.safe?('https://www.linkedin.com/in/jane', hosts:)).to be(true)
      expect(described_class.safe?('https://evil-linkedin.com/in/jane', hosts:)).to be(false)
      expect(described_class.safe?('https://linkedin.com.evil.example/in/jane', hosts:)).to be(false)
    end
  end

  describe '.with_default_scheme' do
    it 'adds https:// only when there is no scheme' do
      expect(described_class.with_default_scheme(' example.com/jobs ')).to eq('https://example.com/jobs')
      expect(described_class.with_default_scheme('http://example.com')).to eq('http://example.com')
      expect(described_class.with_default_scheme('javascript:alert(1)')).to eq('javascript:alert(1)')
      expect(described_class.with_default_scheme(' ')).to be_nil
    end
  end
end
