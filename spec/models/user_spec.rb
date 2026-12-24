RSpec.describe User do
  describe 'associations' do
    it { should have_many(:sessions).dependent(:delete_all) }
    it { should have_many(:identities).dependent(:delete_all) }

    it 'deletes everything the user owns' do
      user = create(:user)
      user.sessions.create!
      create(:identity, user:)
      contact = create(:contact, :with_company, user:)
      create(:application_contact, contact:, application: create(:application, user:, company_id: contact.company_id))

      user.destroy!

      expect([ Session, Identity, Contact, Company, Application, StatusChange, ApplicationContact ].map(&:count)).to all(eq(0))
    end
  end

  describe 'validations' do
    subject { build(:user) }

    it { should validate_presence_of(:email_address) }
    it { should validate_uniqueness_of(:email_address).ignoring_case_sensitivity }
    it { should validate_length_of(:email_address).is_at_most(254) }
    it { should validate_length_of(:password).is_at_least(12) }

    it 'accepts a well-formed email' do
      expect(build(:user, email_address: 'jane.doe+jobs@example.co')).to be_valid
    end

    it 'rejects malformed emails' do
      [ 'plainaddress', 'no-at-sign.com', 'two@@example.com', 'spaces in@example.com', '<script>@x.com' ].each do |email|
        expect(build(:user, email_address: email)).not_to be_valid, "expected #{email.inspect} to be invalid"
      end
    end

    it 'treats emails that differ only by case as duplicates' do
      create(:user, email_address: 'jane@example.com')

      duplicate = build(:user, email_address: 'JANE@Example.com')

      expect(duplicate).not_to be_valid
      expect(duplicate.errors.of_kind?(:email_address, :taken)).to be(true)
    end

    it 'requires a password on create' do
      expect(build(:user, password: nil)).not_to be_valid
    end

    it 'rejects passwords longer than 72 bytes (bcrypt limit)' do
      expect(build(:user, password: 'a' * 73)).not_to be_valid
    end
  end

  describe 'normalization' do
    it 'strips and downcases the email address' do
      user = create(:user, email_address: '  Jane.Doe@Example.COM ')

      expect(user.email_address).to eq('jane.doe@example.com')
    end
  end

  describe '.authenticate_by' do
    let!(:user) { create(:user, email_address: 'jane@example.com', password: 'correct-horse-battery') }

    it 'returns the user for the right credentials, whatever the email case' do
      expect(described_class.authenticate_by(email_address: 'JANE@example.com', password: 'correct-horse-battery')).to eq(user)
    end

    it 'returns nil for a wrong password' do
      expect(described_class.authenticate_by(email_address: 'jane@example.com', password: 'wrong-password-123')).to be_nil
    end
  end

  describe 'password reset token' do
    it 'finds the user by a fresh token and rejects an expired one' do
      user = create(:user)
      token = user.password_reset_token

      expect(described_class.find_by_password_reset_token!(token)).to eq(user)

      travel 16.minutes do
        expect { described_class.find_by_password_reset_token!(token) }
          .to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
      end
    end

    it 'invalidates the token once the password changes' do
      user = create(:user)
      token = user.password_reset_token

      user.update!(password: 'another-long-password')

      expect { described_class.find_by_password_reset_token!(token) }
        .to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
    end
  end

  describe 'settings validations' do
    subject { build(:user) }

    it { should validate_length_of(:name).is_at_most(User::NAME_MAX_LENGTH) }
    it { should validate_inclusion_of(:theme).in_array(%w[system light dark]) }
    it { should validate_inclusion_of(:locale).in_array(%w[en vi]).allow_nil }

    it 'accepts a daily limit from 0 to 1000 only, as an integer' do
      expect(build(:user, llm_daily_limit: 0)).to be_valid
      expect(build(:user, llm_daily_limit: 1000)).to be_valid
      [ -1, 1001, 2.5, 'abc' ].each do |limit|
        expect(build(:user, llm_daily_limit: limit)).not_to be_valid, "expected #{limit.inspect} to be invalid"
      end
    end

    it 'accepts IANA and Rails time zone names, stored as IANA' do
      expect(build(:user, time_zone: 'Asia/Ho_Chi_Minh')).to have_attributes(time_zone: 'Asia/Ho_Chi_Minh', valid?: true)
      expect(build(:user, time_zone: 'Hanoi')).to have_attributes(time_zone: 'Asia/Bangkok', valid?: true)
    end

    it 'rejects unknown or oversized time zones' do
      [ 'Mars/Olympus', '../../etc/passwd', "#{'A' * 70}/B", '' ].each do |zone|
        expect(build(:user, time_zone: zone)).not_to be_valid, "expected #{zone.inspect} to be invalid"
      end
    end

    it 'only accepts keys that look like Claude API keys' do
      expect(build(:user, anthropic_api_key: 'sk-ant-api03-abcdefghijklmnopqrstuvwxyz_-0123')).to be_valid
      [ 'sk-proj-abcdefghijklmnopqrstuvwxyz', 'sk-ant-short', "sk-ant-#{'a' * 30}\nX-Evil: 1", "sk-ant-#{'a' * 30}<script>" ].each do |key|
        expect(build(:user, anthropic_api_key: key)).not_to be_valid, "expected #{key.inspect} to be invalid"
      end
    end

    it 'treats a blank key as no key' do
      expect(build(:user, anthropic_api_key: '   ').anthropic_api_key).to be_nil
    end
  end

  describe 'Claude API key storage' do
    let(:key) { 'sk-ant-api03-secretvalue0123456789abcdWXYZ' }
    let(:user) { create(:user, anthropic_api_key: key) }

    it 'stores the key encrypted at rest' do
      raw = described_class.connection.select_value(
        described_class.where(id: user.id).select(:anthropic_api_key).to_sql
      )

      expect(raw).to be_present
      expect(raw).not_to include(key)
      expect(user.reload.anthropic_api_key).to eq(key)
    end

    it 'masks the saved key for display' do
      expect(user.anthropic_api_key_hint).to eq('sk-ant-…WXYZ')
    end

    it 'keeps showing the saved key, not an unsaved replacement' do
      user.anthropic_api_key = 'sk-ant-api03-replacement0123456789abcdQQQQ'

      expect(user.anthropic_api_key_hint).to eq('sk-ant-…WXYZ')
    end

    it 'never shows the key when the user is inspected' do
      expect(user.inspect).not_to include(key)
    end
  end

  describe '#display_name' do
    it 'uses the name, or the email when there is no name' do
      expect(build(:user, name: '  Jane   Doe ').display_name).to eq('Jane Doe')
      expect(build(:user, name: '', email_address: 'jane@example.com').display_name).to eq('jane@example.com')
    end
  end
end
