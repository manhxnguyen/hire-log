RSpec.describe Auth::FromOmniauth, type: :service do
  subject(:result) { described_class.call(auth) }

  let(:auth) { mock_google_auth(uid: 'g-1', email: 'Jane@Gmail.com') }

  context 'when the identity already exists' do
    let!(:identity) { create(:identity, uid: 'g-1') }

    it 'returns its user without creating anything' do
      expect { result }.not_to change(User, :count)
      expect(result).to eq(identity.user)
    end
  end

  context 'when a user with the same verified email exists' do
    let!(:user) { create(:user, email_address: 'jane@gmail.com') }

    it 'links a Google identity to that user' do
      expect { result }.to change(user.identities, :count).by(1)
      expect(result).to eq(user)
      expect(user.reload.password_set).to be(true)
    end
  end

  context 'when nobody matches' do
    it 'creates a user with a random password they never saw' do
      expect { result }.to change(User, :count).by(1).and change(Identity, :count).by(1)
      expect(result).to have_attributes(email_address: 'jane@gmail.com', password_set: false)
    end
  end

  context 'when Google has not verified the email' do
    let(:auth) { mock_google_auth(uid: 'g-1', email: 'jane@gmail.com', email_verified: false) }

    it 'does not link to an existing account' do
      create(:user, email_address: 'jane@gmail.com')

      expect { expect(result).to be_nil }.not_to change(Identity, :count)
    end

    it 'does not create an account' do
      expect { expect(result).to be_nil }.not_to change(User, :count)
    end
  end

  context 'when the matching user is already linked to another Google account' do
    it 'refuses to link a second one' do
      user = create(:user, email_address: 'jane@gmail.com')
      create(:identity, user:, uid: 'g-other')

      expect { expect(result).to be_nil }.not_to change(Identity, :count)
    end
  end

  context 'when another request created the identity first' do
    it 'returns the user from that identity' do
      identity = create(:identity, uid: 'g-1')
      service = described_class.new(auth)
      allow(service).to receive(:existing_identity).and_return(nil, identity)
      allow(service).to receive(:link_or_create).and_raise(ActiveRecord::RecordNotUnique)

      expect(service.call).to eq(identity.user)
    end
  end

  context 'with an empty auth hash' do
    let(:auth) { nil }

    it { is_expected.to be_nil }
  end
end
