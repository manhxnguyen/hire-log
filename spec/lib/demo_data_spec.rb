RSpec.describe DemoData do
  it 'creates a user with valid data in every part of the app' do
    user = described_class.create(applications: 200, contacts: 10)

    expect(User.authenticate_by(email_address: described_class::EMAIL, password: described_class::PASSWORD)).to eq(user)
    expect(Application.where(user_id: user.id).count).to eq(200)
    expect(Application.where(user_id: user.id).distinct.count(:status)).to be > 5
    [ Application, Company, Contact, InterviewRound, StatusChange, ApplicationContact, InterviewRoundContact ].each do |model|
      records = model.ids.map { model.strict_loading(false).find(it) } # one by one: the validations look things up
      expect(records).to be_present.and(all(be_valid))
    end
    expect(Search::Applications.call(user:, query: 'engineer', scope: Application.where(user_id: user.id))).to be_any
  end

  it 'starts over when it runs again, and leaves other users alone' do
    other = create(:application)

    2.times { described_class.create(applications: 5, contacts: 2) }

    expect(User.where(email_address: described_class::EMAIL).count).to eq(1)
    expect(Application.count).to eq(6)
    expect(Application.exists?(other.id)).to be(true)
  end

  it 'refuses to run in production' do
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new('production'))

    expect { described_class.create }.to raise_error(/public password/)
  end
end
