RSpec.describe AccountDestroyJob do
  include ActiveJob::TestHelper

  it 'deletes every row and file of the user, and nothing of others' do
    create_full_account
    others = row_counts
    expect(others.select { |_, count| count.zero? }).to be_empty # the example covers every table
    user = create_full_account
    blob = Export.find_by!(user_id: user.id).file.blob
    expect(row_counts).to eq(others.transform_values { it * 2 })

    perform_enqueued_jobs { described_class.perform_later(user.id) }

    expect(row_counts).to eq(others)
    expect(blob.service.exist?(blob.key)).to be(false)
  end

  it 'can run again, also after it stopped halfway' do
    user = create_full_account
    Application.where(user_id: user.id).delete_all

    2.times { described_class.perform_now(user.id) }

    expect(User.exists?(user.id)).to be(false)
  end

  it 'tries again when a running job added something meanwhile' do
    user = create(:user)
    calls = 0
    allow(Company).to receive(:where).and_wrap_original do |where, *args, **options|
      (calls += 1) == 1 ? raise(ActiveRecord::InvalidForeignKey) : where.call(*args, **options)
    end

    perform_enqueued_jobs { described_class.perform_later(user.id) }

    expect(User.exists?(user.id)).to be(false)
  end
end
