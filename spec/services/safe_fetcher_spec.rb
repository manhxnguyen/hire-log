RSpec.describe SafeFetcher do
  let(:url) { 'https://acme.com/jobs/1' }

  def reason_for(url, **)
    described_class.call(url, **)
    nil
  rescue SafeFetcher::Error => error
    [ error.class, error.reason ]
  end

  forbidden = [ SafeFetcher::Error, 'forbidden_address' ]
  temporary = [ SafeFetcher::TemporaryError, 'unreachable' ]

  it 'returns the page, asking for it anonymously' do
    request = stub_page(url, body: '<p>Hi</p>').with(headers: { 'User-Agent' => 'Mozilla/5.0 (compatible; JobPageReader/1.0)' })

    expect(described_class.call(url)).to have_attributes(url:, status: 200, body: '<p>Hi</p>', success?: true)
    expect(request).to have_been_requested.once
  end

  describe 'addresses that must never be reached' do
    [ 'http://127.0.0.1/', 'http://localhost/', 'http://10.0.0.1/', 'http://192.168.1.1/', 'http://169.254.169.254/latest/meta-data/',
      'http://[::1]/', 'http://2130706433/', 'http://0x7f.1/', 'file:///etc/passwd', 'ftp://acme.com/', 'gopher://acme.com/',
      'https://user:pass@acme.com/', '', nil ].each do |target|
      it "refuses #{target.inspect}" do
        stub_dns('acme.com', PageHelpers::PUBLIC_IP)

        expect(reason_for(target)).to eq(forbidden)
      end
    end

    %w[127.0.0.1 10.1.2.3 172.16.0.1 192.168.0.10 169.254.169.254 100.64.0.1 0.0.0.0 ::1 fd00::1 fe80::1 ::ffff:127.0.0.1 64:ff9b::a9fe:a9fe].each do |address|
      it "refuses a public name that resolves to #{address}, directly or by redirect" do
        stub_dns('evil.example.com', address)
        expect(reason_for('https://evil.example.com/')).to eq(forbidden)

        stub_page(url, status: 302, headers: { 'Location' => 'https://evil.example.com/' })
        expect(reason_for(url)).to eq(forbidden)
        expect(a_request(:any, /evil/)).not_to have_been_made
      end
    end

    it 'refuses redirects to unsafe URLs' do
      [ 'http://127.0.0.1/', 'http://169.254.169.254/', 'file:///etc/passwd', 'javascript:alert(1)', '//localhost/' ].each do |target|
        stub_page(url, status: 301, headers: { 'Location' => target })
        expect(reason_for(url)).to eq(forbidden), "expected #{target} to be refused"
      end
    end

    it 'connects to the address it checked, even if the name changes afterwards' do
      stub_page(url)
      allow(Resolv).to receive(:getaddresses).with('acme.com').and_return([ PageHelpers::PUBLIC_IP ], [ '127.0.0.1' ])
      allow(Net::HTTP).to receive(:start).and_call_original

      described_class.call(url)

      expect(Net::HTTP).to have_received(:start).once.with('acme.com', 443, nil, hash_including(ipaddr: PageHelpers::PUBLIC_IP))
    end
  end

  describe 'redirects' do
    { '/en/jobs/1' => 'https://acme.com/en/jobs/1', '2' => 'https://acme.com/jobs/2', '?lang=en' => 'https://acme.com/jobs/1?lang=en',
      '//jobs.acme.com/1' => 'https://jobs.acme.com/1', "/vi\u1EC7c l\u00E0m" => 'https://acme.com/vi%E1%BB%87c%20l%C3%A0m' }.each do |location, target|
      it "follows #{location.inspect}" do
        stub_page(target, body: 'ok')
        stub_page(url, status: 302, headers: { 'Location' => location })

        expect(described_class.call(url)).to have_attributes(url: target, body: 'ok')
      end
    end

    it 'stops after three' do
      (1..4).each { |n| stub_page("https://acme.com/#{n}", status: 302, headers: { 'Location' => "/#{n + 1}" }) }
      stub_page('https://acme.com/5', body: 'ok')

      expect(described_class.call('https://acme.com/2').body).to eq('ok')
      expect(reason_for('https://acme.com/1')).to eq([ SafeFetcher::Error, 'blocked' ])
    end
  end

  describe 'limits' do
    it 'refuses more than 2 MB, whatever the status' do
      stub_page(url, body: 'a' * 2.megabytes)
      expect(described_class.call(url).body.size).to eq(2.megabytes)

      [ 200, 302, 403 ].each do |status|
        stub_page(url, status:, body: 'a' * (2.megabytes + 1), headers: { 'Location' => '/2' })
        expect(reason_for(url)).to eq([ SafeFetcher::Error, 'too_large' ])
      end
    end

    it 'only reads the types the caller asked for' do
      stub_page(url, headers: { 'Content-Type' => 'application/pdf' })
      expect(reason_for(url)).to eq([ SafeFetcher::Error, 'unsupported_type' ])

      stub_page(url, body: '{}', headers: { 'Content-Type' => 'application/json' })
      expect(described_class.call(url).body).to eq('{}')
      expect(reason_for(url, types: SafeFetcher::HTML)).to eq([ SafeFetcher::Error, 'unsupported_type' ])
    end

    it 'gives up on a server that never finishes' do
      stub_const('SafeFetcher::TOTAL_TIMEOUT', 0.05)
      stub_dns('acme.com', PageHelpers::PUBLIC_IP)
      stub_request(:get, url).to_return { sleep 1 }

      expect(reason_for(url)).to eq(temporary)
    end
  end

  it 'reports network trouble as temporary' do
    stub_dns('acme.com')
    expect(reason_for(url)).to eq(temporary)

    [ Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, Errno::ECONNRESET, OpenSSL::SSL::SSLError, EOFError, SocketError ].each do |error|
      stub_dns('acme.com', PageHelpers::PUBLIC_IP)
      stub_request(:get, url).to_raise(error)
      expect(reason_for(url)).to eq(temporary), "expected #{error} to be temporary"
    end
  end

  it 'returns error pages with their status' do
    stub_page(url, status: 403, body: 'No', headers: { 'Content-Type' => 'text/plain' })

    expect(described_class.call(url)).to have_attributes(status: 403, body: 'No', success?: false)
  end

  describe 'text encoding' do
    {
      'the header' => [ 'text/html; charset=ISO-8859-1', "caf\xE9".b, "caf\u00E9" ],
      'the meta tag' => [ 'text/html', "<meta charset=\"windows-1251\">\xE4\xE0".b, "<meta charset=\"windows-1251\">\u0434\u0430" ],
      'UTF-8 content' => [ 'text/html', "vi\u1EC7c".b, "vi\u1EC7c" ],
      'nothing' => [ 'text/html', "caf\xE9".b, "caf\u00E9" ],
      'an unknown name' => [ 'text/html; charset=klingon', "vi\u1EC7c".b, "vi\u1EC7c" ],
      'a name Ruby cannot convert' => [ 'text/html; charset=windows-1258', "vi\u1EC7c".b, "vi\u1EC7c" ],
      'a wrong name' => [ 'text/html; charset=utf-8', "caf\xE9".b, "caf\uFFFD" ]
    }.each do |source, (type, body, text)|
      it "is taken from #{source}" do
        stub_page(url, body:, headers: { 'Content-Type' => type })

        expect(described_class.call(url).body).to eq(text)
      end
    end
  end
end
