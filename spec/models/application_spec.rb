RSpec.describe Application do
  subject { build(:application) }

  def history(application)
    StatusChange.where(application:).order(:id).pluck(:from_status, :to_status)
  end

  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:company).optional }

    it 'deletes its history and contact links, but not the contact' do
      link = create(:application_contact)

      expect { described_class.find(link.application_id).destroy! }
        .to change(StatusChange, :count).by(-1).and change(ApplicationContact, :count).by(-1).and(not_change(Contact, :count))
    end

    it 'survives its company, unlinked' do
      application = create(:application, :with_company)

      Company.find(application.company_id).destroy!

      expect(described_class.where(id: application.id).pluck(:company_id)).to eq([ nil ])
    end
  end

  describe 'validations' do
    it { should validate_presence_of(:title) }
    it { should validate_length_of(:title).is_at_most(300) }
    it { should validate_length_of(:description).is_at_most(100_000) }
    it { should validate_length_of(:notes).is_at_most(20_000) }

    it 'rejects unknown enum values' do
      expect(build(:application, status: nil)).not_to be_valid
      %i[status location_type employment_type source salary_period extraction_status].each do |attribute|
        expect(build(:application, attribute => 'bogus')).not_to be_valid, "expected #{attribute} to be validated"
      end
    end

    it 'rejects unsafe URLs in every URL field' do
      %i[source_url official_url linkedin_url].each do |attribute|
        expect(build(:application, attribute => 'javascript:alert(1)')).not_to be_valid, "expected #{attribute} to be validated"
      end
      expect(build(:application, linkedin_url: 'https://evil.example/jobs')).not_to be_valid
    end

    it 'validates the salary' do
      expect(build(:application, salary_min: 100, salary_max: 100, salary_currency: 'usd')).to be_valid
      expect(build(:application, salary_min: 200, salary_max: 100)).not_to be_valid
      expect(build(:application, salary_min: -1)).not_to be_valid
      expect(build(:application, salary_min: 'abc')).not_to be_valid
      expect(build(:application, salary_currency: 'dollars')).not_to be_valid
    end

    it "cannot use another user's company" do
      expect(build(:application, company: create(:company))).not_to be_valid
    end
  end

  describe 'status history' do
    it 'starts on create, for the default status too' do
      expect(history(create(:application))).to eq([ [ nil, 'wishlist' ] ])
      expect(history(create(:application, status: 'interviewing'))).to eq([ [ nil, 'interviewing' ] ])
    end

    it 'records every status change, and nothing else' do
      application = create(:application)

      application.update!(status: 'applied')
      application.update!(notes: 'Called them')
      application.update!(status: 'rejected')

      expect(history(application)).to eq([ [ nil, 'wishlist' ], %w[wishlist applied], %w[applied rejected] ])
    end

    it 'cannot be edited afterwards' do
      change = StatusChange.find_by!(application: create(:application))

      expect { change.update!(to_status: 'offer') }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end
  end

  describe 'applied_at' do
    it "is today in the user's time zone when moving to applied" do
      travel_to Time.utc(2026, 1, 1, 23, 0) do
        application = create(:application)
        Time.use_zone('Asia/Ho_Chi_Minh') { application.update!(status: 'applied') }

        expect(application.applied_at).to eq(Date.new(2026, 1, 2))
      end
    end

    it 'keeps a date that is already set, and stays empty for other statuses' do
      expect(create(:application, status: 'applied', applied_at: '2025-12-01').applied_at).to eq(Date.new(2025, 12, 1))
      expect(create(:application, status: 'interviewing').applied_at).to be_nil
    end
  end

  it 'moves last_activity_at on an edit, not on a save without changes' do
    application = travel_to(2.days.ago) { create(:application) }

    expect { application.save! }.not_to change(application, :last_activity_at)
    expect { application.update!(title: 'New title') }.to change(application, :last_activity_at)
  end
end
