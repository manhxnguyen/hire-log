RSpec.describe InterviewRound do
  subject { build(:interview_round) }

  describe 'associations' do
    it { should belong_to(:application) }

    it 'goes away with its application or on its own, but the interviewers stay' do
      links = create_list(:interview_round_contact, 2)

      expect { described_class.find(links.first.interview_round_id).destroy! }
        .to change(InterviewRoundContact, :count).by(-1).and(not_change(Contact, :count))
      application_id = described_class.where(id: links.last.interview_round_id).pick(:application_id)
      expect { Application.find(application_id).destroy! }
        .to change(described_class, :count).by(-1).and change(InterviewRoundContact, :count).by(-1).and(not_change(Contact, :count))
    end

    it 'survives a deleted interviewer' do
      link = create(:interview_round_contact)

      expect { Contact.find(link.contact_id).destroy! }
        .to change(InterviewRoundContact, :count).by(-1).and(not_change(described_class, :count))
    end
  end

  describe 'validations' do
    it { should validate_length_of(:name).is_at_most(200) }
    it { should validate_length_of(:notes).is_at_most(20_000) }

    it 'rejects unknown enum values, but the type may be blank' do
      expect(build(:interview_round, interview_type: 'bogus')).not_to be_valid
      expect(build(:interview_round, outcome: 'bogus')).not_to be_valid
      expect(build(:interview_round, interview_type: '')).to be_valid
    end

    it 'keeps the round number and the date within reason' do
      expect(build(:interview_round, position: 0)).not_to be_valid
      expect(build(:interview_round, position: 100)).not_to be_valid
      expect(build(:interview_round, position: 'abc')).not_to be_valid
      expect(build(:interview_round, scheduled_at: '275760-01-01T10:00')).not_to be_valid
    end
  end

  describe 'round number' do
    it 'continues after the last round of the same application' do
      application = create(:application)
      create(:interview_round, position: 7)
      create(:interview_round, application:, position: 3)

      expect(create(:interview_round, application:).position).to eq(4)
      expect(create(:interview_round).position).to eq(1)
    end

    it 'stops at the highest allowed number' do
      round = create(:interview_round, position: 99)

      expect(described_class.next_position(round.application_id)).to eq(99)
    end
  end

  describe '.in_order' do
    it 'sorts by number, then by date with unscheduled rounds last' do
      application = create(:application)
      third = create(:interview_round, application:, position: 2)
      second = create(:interview_round, application:, position: 2, scheduled_at: 1.day.from_now)
      first = create(:interview_round, application:, position: 1, scheduled_at: 1.week.from_now)

      expect(described_class.in_order.ids).to eq([ first, second, third ].map(&:id))
    end
  end
end
