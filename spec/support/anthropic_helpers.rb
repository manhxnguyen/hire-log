# WebMock stubs for the Anthropic API (no real HTTP in tests).
module AnthropicHelpers
  MESSAGES_URL = 'https://api.anthropic.com/v1/messages'.freeze
  JOB_ANSWER = {
    is_job_posting: true, title: 'Rails Engineer', company_name: 'Acme', location_type: 'remote', employment_type: 'full_time',
    salary_min: 100_000, salary_max: 120_000, salary_currency: 'USD', salary_period: 'year', description: "## About\n\nWe use **Rails**."
  }.freeze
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

  # Claude's answer about a job. `answer` changes single fields of JOB_ANSWER, or is the raw text.
  def stub_claude(answer = {}, stop_reason: 'end_turn')
    text = answer.is_a?(Hash) ? JOB_ANSWER.merge(answer).to_json : answer
    stub_request(:post, MESSAGES_URL).to_return_json(body: {
      id: 'msg_1', type: 'message', role: 'assistant', model: Llm::MODEL, content: [ { type: 'text', text: } ],
      stop_reason:, stop_sequence: nil, usage: { input_tokens: 1500, output_tokens: 300 }
    })
  end

  # `x-should-retry` keeps the SDK from waiting and trying again within one call.
  def stub_claude_error(status, message: 'nope')
    stub_request(:post, MESSAGES_URL)
      .to_return_json(status:, headers: { 'x-should-retry' => 'false' }, body: { type: 'error', error: { type: 'some_error', message: } })
  end
end

RSpec.configure do |config|
  config.include AnthropicHelpers
end
