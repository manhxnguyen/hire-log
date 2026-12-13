RSpec.describe 'Content Security Policy' do
  before { sign_in create(:user) }

  subject(:policy) do
    get root_path
    response.headers['Content-Security-Policy']
  end

  it 'only allows same-origin resources by default' do
    expect(policy).to include("default-src 'self'")
  end

  it 'requires a nonce for scripts and styles (no unsafe-inline)' do
    expect(policy).to match(/script-src 'self' 'nonce-[^']+'/)
    expect(policy).to match(/style-src 'self' 'nonce-[^']+'/)
    expect(policy).not_to include('unsafe-inline')
    expect(policy).not_to include('unsafe-eval')
  end

  it 'blocks plugins and framing' do
    expect(policy).to include("object-src 'none'")
    expect(policy).to include("frame-ancestors 'none'")
  end

  it 'adds the same nonce to every inline script in the page' do
    get root_path
    nonce = response.headers['Content-Security-Policy'][/'nonce-([^']+)'/, 1]

    script_tags = response.body.scan(/<script\b[^>]*>/)
    expect(script_tags).not_to be_empty
    expect(script_tags).to all(include(%(nonce="#{nonce}")))
  end

  it 'sends the same policy on the sign-in page' do
    delete session_path
    get new_session_path

    expect(response.headers['Content-Security-Policy']).to match(/script-src 'self' 'nonce-[^']+'/)
  end
end
