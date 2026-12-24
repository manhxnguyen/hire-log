RSpec.describe Llm::ValidateKey do
  let(:key) { 'sk-ant-api03-validkey0123456789abcdefWXYZ' }

  it 'is valid when Anthropic accepts the key' do
    stub = stub_anthropic_key_check(key:)

    expect(described_class.call(key)).to eq(:valid)
    expect(stub).to have_been_requested.once
  end

  it 'is invalid when Anthropic rejects the key (401)' do
    stub_anthropic_key_check(status: 401)

    expect(described_class.call(key)).to eq(:invalid)
  end

  it 'is invalid when the key has no permission (403)' do
    stub_anthropic_key_check(status: 403)

    expect(described_class.call(key)).to eq(:invalid)
  end

  it 'is unavailable when Anthropic has a server error' do
    stub_anthropic_key_check(status: 500)

    expect(described_class.call(key)).to eq(:unavailable)
  end

  it 'is unavailable when the request times out' do
    stub_request(:get, AnthropicHelpers::MODEL_URL).to_timeout

    expect(described_class.call(key)).to eq(:unavailable)
  end

  it 'always calls api.anthropic.com, whatever ANTHROPIC_BASE_URL says' do
    stub = stub_anthropic_key_check
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('ANTHROPIC_BASE_URL').and_return('https://attacker.example')

    described_class.call(key)

    expect(stub).to have_been_requested
  end
end
