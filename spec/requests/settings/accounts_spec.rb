RSpec.describe 'Account data in the settings' do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }
  let(:password) { 'correct-horse-battery' }

  before { sign_in user }

  def html = Nokogiri::HTML5(response.body)

  it 'requires sign-in' do
    delete session_path
    delete settings_account_path, params: { password: }

    expect(response).to redirect_to(new_session_path)
    expect(AccountDestroyJob).not_to have_been_enqueued
  end

  it 'deletes the account and signs out everywhere' do
    session_cookie = cookies[:session_id]

    delete settings_account_path, params: { password: }

    expect(response).to redirect_to(new_session_path)
    expect(flash[:notice]).to eq('Your account is closed. Its data is being deleted.')
    expect(AccountDestroyJob).to have_been_enqueued.with(user.id)
    cookies[:session_id] = session_cookie
    get settings_path
    expect(response).to redirect_to(new_session_path)
  end

  it 'only ever deletes the signed-in user' do
    other = create(:user)

    delete settings_account_path, params: { id: other.id, user_id: other.id, user: other.id, password: }

    expect(AccountDestroyJob).to have_been_enqueued.once.with(user.id)
  end

  it 'refuses a wrong or malformed password' do
    [ { password: 'wrong' }, { password: [ password ] }, { password: { a: password } }, {} ].each do |params|
      delete settings_account_path, params: params
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('That is not your password.')
    end
    expect(AccountDestroyJob).not_to have_been_enqueued
  end

  it 'limits how often a password can be tried' do
    6.times { delete settings_account_path, params: { password: 'wrong' } }

    expect(response).to redirect_to(settings_path)
    expect(flash[:alert]).to eq('Too many attempts. Please try again in a few minutes.')
  end

  it 'asks for the email address of users without a password' do
    user.update!(password_set: false)

    get settings_path
    expect(html.at_css('#delete_account input[type=email]')).to be_present
    expect(html.at_css('#delete_account input[type=password]')).to be_nil

    delete settings_account_path, params: { email_address: user.email_address }
    expect(response).to redirect_to(new_session_path)
  end

  it 'exports all data, whatever filters are sent, and shows it only in the settings' do
    create(:application, user:, applied_at: 1.year.ago)

    post exports_path, params: { status: [ 'offer' ], export: { format: 'full' } }, headers: { 'Referer' => settings_url }
    expect(response).to redirect_to(settings_url)
    get settings_path
    expect(html.at_css('#export_full button')['disabled']).to be_present
    perform_enqueued_jobs(only: ExportJob)

    get settings_path
    link = html.at_css('#your_data a')
    expect(link.text).to eq('Download ZIP (1 application)')
    get link['href']
    expect(response.media_type).to eq('application/zip')
    expect(response.headers['Content-Disposition']).to match(/filename="hirelog-data-[\d-]+\.zip"/)
    expect(response.body).to start_with('PK')

    get applications_path(range: 'all')
    expect(html.css('#exports a')).to be_empty
    expect(html.css('#exports form').map { it['id'] }).to eq(%w[export_csv export_pdf])
  end
end
