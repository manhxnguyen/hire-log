RSpec.describe LlmUsage do
  it 'stays when its application is deleted, and goes with its user' do
    application = create(:application)
    usage = create(:llm_usage, user: application.user, application:)

    Application.find(application.id).destroy!
    expect(described_class.where(id: usage.id).pick(:application_id)).to be_nil
    expect(described_class.count).to eq(1)

    User.find(usage.user_id).destroy!
    expect(described_class.count).to eq(0)
  end
end
