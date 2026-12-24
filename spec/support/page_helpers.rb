# Fake web pages for code that fetches URLs: no real DNS or HTTP.
module PageHelpers
  PUBLIC_IP = '93.184.216.34'.freeze

  def stub_dns(host, *addresses)
    allow(Resolv).to receive(:getaddresses).and_return([]) unless @dns_stubbed
    @dns_stubbed = true
    allow(Resolv).to receive(:getaddresses).with(host).and_return(addresses)
  end

  def stub_page(url, body: '', status: 200, headers: {})
    stub_dns(URI(url).host, PUBLIC_IP)
    stub_request(:get, url).to_return(status:, body:, headers: { 'Content-Type' => 'text/html; charset=utf-8' }.merge(headers))
  end
end

RSpec.configure { it.include PageHelpers }
