RSpec.describe ApplicationCable::Connection, type: :channel do
  it 'accepts a signed-in user' do
    session = create(:user).sessions.create!
    cookies.signed[:session_id] = session.id

    connect '/cable'

    expect(connection.current_user.id).to eq(session.user_id)
  end

  it 'rejects anyone else' do
    expect { connect '/cable' }.to have_rejected_connection

    cookies.signed[:session_id] = 0
    expect { connect '/cable' }.to have_rejected_connection
  end
end
