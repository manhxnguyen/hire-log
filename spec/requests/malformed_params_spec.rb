RSpec.describe 'Malformed params' do
  it 'refuses null bytes anywhere, also for guests' do
    post session_path, params: { email_address: "a\0", password: 'x' }
    expect(response).to have_http_status(:bad_request)

    sign_in create(:user)
    [ { q: "a\0" }, { status: [ "a\0" ] }, { "a\0" => { b: 'c' } }, { a: { "b\0" => 'c' } } ].each do |params|
      get companies_path(params)
      expect(response).to have_http_status(:bad_request)
    end
  end

  it 'treats lists and hashes as a wrong email or password' do
    user = create(:user)

    [ { password: [ 'correct-horse-battery' ] }, { password: { a: 'b' } }, { email_address: [ 'x' ] }, {} ].each do |params|
      post session_path, params: { email_address: user.email_address, **params }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
