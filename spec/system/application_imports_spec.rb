RSpec.describe 'Pasting a job URL' do
  # Broadcasts reach the browser only with a real cable adapter.
  around do |example|
    config = ActionCable.server.config
    original = config.cable
    config.cable = { 'adapter' => 'async' }
    ActionCable.server.restart
    example.run
  ensure
    config.cable = original
    ActionCable.server.restart
  end

  def read_job(application)
    stub_page(application.source_url, status: 403)
    perform_enqueued_jobs do
      JobExtractionJob.perform_later(application)
      yield
    end
  end

  it 'adds the application and updates its status without a reload', :js do
    sign_in create(:user)
    within('#dashboard_import') do
      fill_in 'Job URL', with: 'jobs.lever.co/acme/42'
      click_on 'Save job'
    end
    expect(page).to have_css('h1', text: 'Job at jobs.lever.co')
    expect(page).to have_css('#extraction .badge', text: 'Waiting')
    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    fill_in 'Or a new contact', with: 'Jane D'

    read_job(Application.last) do
      expect(page).to have_css('#extraction .badge', text: 'Needs manual import')
      expect(page).to have_field('Or a new contact', with: 'Jane D')
      expect(page).to have_text('Job saved.')
    end
  end

  it 'fills in the page by itself when the job could be read', :js do
    user = create(:user)
    application = create(:application, user:, title: nil, source_url: 'https://acme.com/jobs/1', extraction_status: 'pending')
    sign_in user
    visit application_path(application)
    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    posting = { '@type' => 'JobPosting', title: 'Rails Engineer', hiringOrganization: 'Acme', description: '<p>We use <b>Hotwire</b></p>' }
    stub_page(application.source_url, body: %(<script type="application/ld+json">#{posting.to_json}</script>))

    perform_enqueued_jobs do
      JobExtractionJob.perform_later(Application.find(application.id))
      expect(page).to have_css('h1', text: 'Rails Engineer')
    end
    expect(page).to have_link('Acme')
    expect(page).to have_css('strong', text: 'Hotwire')
    expect(page).to have_no_css('#extraction .badge')
  end

  it 'reads a pasted description when the page is blocked', :js do
    user = create(:user, :with_api_key)
    application = create(:application, user:, title: nil, source_url: 'https://www.linkedin.com/jobs/view/1', extraction_status: 'needs_review',
                                       extraction_error: 'blocked')
    sign_in user
    visit application_path(application)
    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    fill_in 'pasted_text', with: "About us\nWe use Rails."
    stub_claude
    click_on 'Save description'
    expect(page).to have_text('Job description saved.')
    expect(page).to have_css('#extraction .badge', text: 'Waiting')
    expect(page).to have_no_css('#paste_description')

    perform_enqueued_jobs do
      JobExtractionJob.perform_later(Application.find(application.id))
      expect(page).to have_css('h1', text: 'Rails Engineer')
    end
    expect(page).to have_css('.markdown', text: 'We use Rails.')
    expect(page).to have_no_css('#extraction .badge')
    expect(page).to have_css('#paste_description:not([open])')
  end

  it 'refreshes the list, and leaves a URL being typed alone', :js do
    user = create(:user)
    application = create(:application, user:, title: nil, source_url: 'https://acme.com/jobs/1', extraction_status: 'pending')
    sign_in user
    click_on 'Applications'
    expect(page).to have_css('td, th', text: 'Waiting')
    expect(page).to have_css('turbo-cable-stream-source[connected]', visible: :all)
    fill_in 'Job URL', with: 'https://acme.com/jo'

    read_job(application) do
      expect(page).to have_css('td, th', text: 'Needs manual import')
      expect(page).to have_field('Job URL', with: 'https://acme.com/jo')
    end
  end
end
