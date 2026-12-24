# WebMock stubs for the Anthropic Models API used to validate keys (no real HTTP in tests).
module AnthropicHelpers
  MODEL_URL = "https://api.anthropic.com/v1/models/#{Llm::MODEL}".freeze

  def stub_anthropic_key_check(status: 200, key: nil)
    body =
      if status == 200
        { type: 'model', id: Llm::MODEL, display_name: 'Claude Haiku 5.5', created_at: '2026-10-01T00:00:00Z' }
      else
        { type: 'error', error: { type: 'authentication_error', message: 'invalid x-api-key' } }
      end

    request = stub_request(:get, MODEL_URL)
    # anthropic 2.x sends the key as a Bearer token.
    request = request.with(headers: { 'Authorization' => "Bearer #{key}" }) if key
    request.to_return(status:, body: body.to_json, headers: { 'Content-Type' => 'application/json' })
  end
end

RSpec.configure do |config|
  config.include AnthropicHelpers
end
