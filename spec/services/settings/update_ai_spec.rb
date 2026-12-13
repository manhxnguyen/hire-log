RSpec.describe Settings::UpdateAi do
  let(:user) { create(:user) }
  let(:key) { 'sk-ant-api03-newkey0123456789abcdefghWXYZ' }

  def call(params) = described_class.call(user, ActionController::Parameters.new(params).permit!)

  it 'saves a key that Anthropic accepts and records when it was checked' do
    stub_anthropic_key_check(key:)

    freeze_time do
      expect(call(anthropic_api_key: key, llm_daily_limit: '20')).to be(true)
      expect(user.reload).to have_attributes(anthropic_api_key: key, llm_daily_limit: 20, api_key_validated_at: Time.current)
    end
  end

  it 'does not save a key that Anthropic rejects' do
    stub_anthropic_key_check(status: 401)

    expect(call(anthropic_api_key: key)).to be(false)
    expect(user.errors.of_kind?(:anthropic_api_key, :rejected)).to be(true)
    expect(user.reload.anthropic_api_key).to be_nil
  end

  it 'does not save a key it could not check' do
    stub_anthropic_key_check(status: 503)

    expect(call(anthropic_api_key: key)).to be(false)
    expect(user.errors.of_kind?(:anthropic_api_key, :unverifiable)).to be(true)
  end

  it 'does not call Anthropic for a malformed key' do
    expect(call(anthropic_api_key: 'not-a-key')).to be(false)
    expect(user.errors.of_kind?(:anthropic_api_key, :invalid)).to be(true)
    expect(a_request(:get, AnthropicHelpers::MODEL_URL)).not_to have_been_made
  end

  it 'keeps the saved key when the key field is left blank' do
    user = create(:user, :with_api_key)
    saved_key = user.anthropic_api_key

    expect(described_class.call(user, ActionController::Parameters.new(anthropic_api_key: '', llm_daily_limit: '7').permit!)).to be(true)
    expect(user.reload).to have_attributes(anthropic_api_key: saved_key, llm_daily_limit: 7)
    expect(a_request(:get, AnthropicHelpers::MODEL_URL)).not_to have_been_made
  end

  it 'rejects a limit out of range without checking the key' do
    expect(call(anthropic_api_key: key, llm_daily_limit: '5000')).to be(false)
    expect(a_request(:get, AnthropicHelpers::MODEL_URL)).not_to have_been_made
  end
end
