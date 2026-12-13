RSpec.describe User do
  describe 'associations' do
    it { should have_many(:sessions).dependent(:destroy) }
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
end
