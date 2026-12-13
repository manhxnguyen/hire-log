RSpec.describe Identity do
  subject { build(:identity) }

  describe 'associations' do
    it { is_expected.to belong_to(:user) }
  end

  describe 'validations' do
    it { is_expected.to validate_inclusion_of(:provider).in_array(Identity::PROVIDERS) }
    it { is_expected.to validate_presence_of(:uid) }
    it { is_expected.to validate_length_of(:uid).is_at_most(255) }
    it { is_expected.to validate_uniqueness_of(:uid).scoped_to(:provider) }
    it { is_expected.to validate_uniqueness_of(:provider).scoped_to(:user_id) }
  end
end
