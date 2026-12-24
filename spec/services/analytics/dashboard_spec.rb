RSpec.describe Analytics::Dashboard do
  let(:user) { create(:user) }

  def dashboard(**filters) = described_class.call(user: User.find(user.id), filter: Applications::Filter.new(user, { range: 'all', **filters }))

  # An application that went through these statuses.
  def add(*statuses, rounds: 0, **attributes)
    application = create(:application, user:, status: statuses.first, **attributes)
    statuses.drop(1).each { application.update!(status: it) }
    rounds.times { create(:interview_round, application:) }
    application
  end

  def update_round(round, **attributes)
    application = Application.find(round.application_id)
    InterviewRounds::Save.call(user:, application:, round:, attributes:)
  end

  it 'counts applications, offers and the success of interviews' do
    add('applied', 'offer', 'rejected', rounds: 2)
    add('applied', 'accepted', rounds: 1)
    add('interviewing', rounds: 1)
    add('interviewing', 'offer') # its interviews were not written down
    add('applied')
    create(:interview_round, application: create(:application, status: 'offer'))

    numbers = dashboard.numbers

    expect(numbers).to have_attributes(counts: { 'rejected' => 1, 'accepted' => 1, 'interviewing' => 1, 'offer' => 1, 'applied' => 1 },
                                       total: 5, offers: 3, interviewed: 3, succeeded: 2, success_rate: 67)
  end

  it 'has no success rate without interviews' do
    add('applied')

    expect(dashboard.numbers.success_rate).to be_nil
  end

  it 'only counts the applications of the filter' do
    add('offer', rounds: 1, applied_at: 60.days.ago)
    add('applied')

    expect(dashboard(range: '30d').numbers).to have_attributes(total: 1, offers: 0, interviewed: 0)
    expect(dashboard.numbers).to have_attributes(total: 2, offers: 1, interviewed: 1)
  end

  describe 'cache' do
    it 'does not count again while nothing changed' do
      add('applied')
      dashboard.numbers
      allow(StatusChange).to receive(:where).and_call_original

      expect(dashboard.numbers.total).to eq(1)
      expect(StatusChange).not_to have_received(:where)
    end

    it 'follows new, changed and deleted applications' do
      first = add('applied')
      expect(dashboard.numbers.counts).to eq('applied' => 1)
      add('applied')
      expect(dashboard.numbers.counts).to eq('applied' => 2)
      first.update!(status: 'offer')
      expect(dashboard.numbers).to have_attributes(counts: { 'applied' => 1, 'offer' => 1 }, offers: 1)
      first.destroy!
      expect(dashboard.numbers).to have_attributes(counts: { 'applied' => 1 }, offers: 0)
    end

    it 'follows interview rounds' do
      application = add('applied')
      expect(dashboard.numbers.interviewed).to eq(0)

      update_round(application.interview_rounds.new, name: 'Call')

      expect(dashboard.numbers.interviewed).to eq(1)
    end

    it 'moves on with the day' do
      add('applied')
      expect(dashboard(range: '7d').numbers.total).to eq(1)

      travel_to(8.days.from_now) { expect(dashboard(range: '7d').numbers.total).to eq(0) }
    end
  end

  describe '#upcoming' do
    # Uses what the page shows, so that Bullet sees why it is loaded.
    def upcoming(...) = dashboard(...).upcoming.map { [ it.name, it.application.company&.name, it.interviewers.map(&:name) ].first }

    it 'has the next two weeks, soonest first' do
      travel_to Time.utc(2026, 3, 2, 12)
      open = add('interviewing')
      names = { 'Past' => -1.hour, 'Later' => 3.days, 'Soon' => 1.hour, 'Last day' => 14.days + 11.hours, 'Too late' => 15.days }
      names.each { |name, time| create(:interview_round, application: open, name:, scheduled_at: time.from_now) }
      create(:interview_round, application: open, name: 'No date')
      create(:interview_round, application: open, name: 'Finished', scheduled_at: 1.day.from_now, outcome: 'passed')
      create(:interview_round, application: add('rejected'), name: 'Closed', scheduled_at: 1.day.from_now)
      create(:interview_round, application: create(:application), name: 'Theirs', scheduled_at: 1.day.from_now)

      expect(upcoming(range: '7d')).to eq([ 'Soon', 'Later', 'Last day' ])
    end

    it "ends with the user's day" do
      travel_to Time.utc(2026, 3, 2, 12)
      create(:interview_round, application: add('interviewing'), name: 'Late', scheduled_at: Time.utc(2026, 3, 16, 20))

      expect(upcoming).to eq(%w[Late])
      Time.use_zone('Asia/Ho_Chi_Minh') { expect(upcoming).to be_empty }
    end
  end
end
