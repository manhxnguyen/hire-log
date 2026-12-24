RSpec.describe Accounts::Destroy do
  include ActiveJob::TestHelper

  let(:user) { create_full_account(email_address: 'jane@example.com') }

  it 'closes the account at once and deletes it in the background' do
    reset_token = user.password_reset_token

    expect(described_class.call(user:, password: 'correct-horse-battery')).to be(true)

    expect(AccountDestroyJob).to have_been_enqueued.with(user.id)
    expect(User.authenticate_by(email_address: 'jane@example.com', password: 'correct-horse-battery')).to be_nil
    expect(User.find_by_password_reset_token(reset_token)).to be_nil
    expect(User.find(user.id)).to have_attributes(name: nil, anthropic_api_key: nil)
    expect(Session.where(user_id: user.id)).to be_empty
    expect(Identity.where(user_id: user.id)).to be_empty
    expect(build(:user, email_address: 'jane@example.com')).to be_valid # free to sign up again
  end

  it 'refuses a wrong password' do
    [ nil, '', 'wrong' ].each do |password|
      expect(described_class.call(user:, password:, email_address: user.email_address)).to be(false)
    end

    expect(user.errors[:base]).to eq([ 'That is not your password. Your account was not deleted.' ] * 3)
    expect(AccountDestroyJob).not_to have_been_enqueued
    expect(User.find(user.id).email_address).to eq('jane@example.com')
  end

  it 'asks users who only use Google for their email address' do
    user.update!(password_set: false)

    expect(described_class.call(user:, email_address: 'john@example.com')).to be(false)
    expect(described_class.call(user:)).to be(false)
    expect(described_class.call(user:, email_address: ' Jane@Example.com ')).to be(true)
  end

  it 'changes nothing when the deletion can not be queued' do
    allow(AccountDestroyJob).to receive(:perform_later).and_raise('queue is down')

    expect { described_class.call(user:, password: 'correct-horse-battery') }.to raise_error('queue is down')
    expect(User.find(user.id).email_address).to eq('jane@example.com')
    expect(Session.where(user_id: user.id)).to be_present
  end
end
