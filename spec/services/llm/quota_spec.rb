RSpec.describe Llm::Quota do
  let(:user) { create(:user, llm_daily_limit: 1) }

  def reserve = described_class.reserve(user:, application: nil)

  it 'allows as many requests as the limit, counting the ones still running' do
    expect(reserve).to have_attributes(user_id: user.id, model: 'claude-haiku-5-5', success: nil)
    expect(reserve).to be_nil

    user.update!(llm_daily_limit: 2)
    expect(reserve).to be_a(LlmUsage)
  end

  it 'allows nothing with a limit of 0' do
    user.update!(llm_daily_limit: 0)

    expect(reserve).to be_nil
  end

  it 'does not count failures that cost nothing, nor other users' do
    create(:llm_usage)
    create(:llm_usage, user:, success: false, input_tokens: 0)
    expect(reserve).to be_present

    LlmUsage.delete_all
    create(:llm_usage, user:, success: false, input_tokens: 10)
    expect(reserve).to be_nil
  end

  it "starts again at midnight in the user's time zone" do
    user.update!(time_zone: 'Asia/Ho_Chi_Minh') # midnight is 17:00 UTC

    travel_to(Time.utc(2026, 12, 24, 16, 59)) { expect(reserve).to be_present }
    travel_to(Time.utc(2026, 12, 24, 16, 59, 30)) { expect(reserve).to be_nil }
    travel_to(Time.utc(2026, 12, 24, 17, 0)) { expect(reserve).to be_present }
  end

  describe 'at the same moment' do
    self.use_transactional_tests = false

    after do
      LlmUsage.delete_all
      User.delete_all
    end

    it 'does not let two jobs go over the limit together' do
      user
      results = Array.new(4) { Thread.new { ActiveRecord::Base.connection_pool.with_connection { reserve } } }.map(&:value)

      expect(results.compact.size).to eq(1)
    end
  end
end
