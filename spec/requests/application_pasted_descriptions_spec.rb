RSpec.describe 'Pasting a job description' do
  let(:user) { create(:user, :with_api_key) }
  let(:application) do
    create(:application, user:, title: nil, source_url: 'https://www.linkedin.com/jobs/view/1', extraction_status: 'needs_review', extraction_error: 'blocked')
  end

  before { sign_in user }

  def paste(text, to: application) = post(application_pasted_description_path(to), params: { text: })

  def saved(record = application) = Application.find(record.id)

  def panel
    get application_path(application)
    Nokogiri::HTML5(response.body).at_css('#paste_description')
  end

  it 'saves the text and reads the other fields from it, without opening the page' do
    stub_claude({ description: 'Not what the user pasted' })

    paste("About us\r\n\tWe use\u00A0Rails.\u200B")
    expect(response).to redirect_to(application)
    expect(saved).to have_attributes(description: "About us\n We use Rails.", extraction_status: 'pending', user_edited_fields: %w[description])

    perform_enqueued_jobs
    expect(saved).to have_attributes(title: 'Rails Engineer', description: "About us\n We use Rails.", salary_max: 120_000, extraction_status: 'done')
    expect(Company.find(saved.company_id).name).to eq('Acme')
  end

  it 'keeps what is already known' do
    application.update!(title: 'My title', user_edited_fields: %w[title], location_type: 'onsite', salary_min: 5)
    stub_claude

    paste('We use Rails.')
    perform_enqueued_jobs

    expect(saved).to have_attributes(title: 'My title', location_type: 'onsite', employment_type: 'full_time', salary_min: 5, salary_max: nil)
  end

  it 'only saves the text without a key or beyond the daily limit, and says why' do
    { { anthropic_api_key: nil } => 'no_api_key', { anthropic_api_key: attributes_for(:user, :with_api_key)[:anthropic_api_key], llm_daily_limit: 0 } => 'daily_limit' }
      .each do |settings, reason|
        User.find(user.id).update!(settings)

        paste("Text for #{reason}")
        perform_enqueued_jobs

        expect(saved).to have_attributes(description: "Text for #{reason}", extraction_status: 'needs_review', extraction_error: reason)
      end
    expect(a_request(:any, /anthropic/)).not_to have_been_made
  end

  it 'reads the pasted text again on a retry' do
    User.find(user.id).update!(llm_daily_limit: 0)
    paste('We use Rails.')
    perform_enqueued_jobs
    User.find(user.id).update!(llm_daily_limit: 5)
    stub_claude

    post application_extraction_path(application)
    perform_enqueued_jobs

    expect(saved.extraction_status).to eq('done')
  end

  it 'asks for the rest when the text does not describe one job' do
    stub_claude({ is_job_posting: false })

    paste('Hello')
    perform_enqueued_jobs

    expect(saved).to have_attributes(description: 'Hello', extraction_status: 'needs_review', extraction_error: 'incomplete')
  end

  it 'works for an application added by hand' do
    manual = create(:application, user:, title: 'By hand')
    stub_claude

    paste('We use Rails.', to: manual)
    perform_enqueued_jobs

    expect(saved(manual)).to have_attributes(title: 'By hand', location_type: 'remote', extraction_status: 'done')
  end

  it 'refuses an empty or too long text, and shows the text again' do
    [ '  ', '', { a: 1 }, [ 'x' ] ].each do |text|
      paste(text)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Job description can&#39;t be blank').or include("Job description can't be blank")
    end

    paste("Too long #{'a' * 100_000}")
    expect(response).to have_http_status(:unprocessable_content)
    field = Nokogiri::HTML5(response.body).at_css('#paste_description[open] textarea')
    expect(field.text).to include('Too long')
    expect(saved).to have_attributes(description: nil, extraction_error: 'blocked')
    expect(enqueued_jobs.pluck('job_class')).not_to include('JobExtractionJob')
  end

  it 'waits while the page is being read' do
    Application.where(id: application.id).update_all(extraction_status: 'processing')
    expect(panel).to be_nil

    paste('We use Rails.')

    expect(response).to have_http_status(:unprocessable_content)
    expect(saved).to have_attributes(description: nil, extraction_status: 'processing')
  end

  it 'is open when the job could not be read, and closed otherwise' do
    expect(panel['open']).not_to be_nil

    Application.where(id: application.id).update_all(description: 'Text', extraction_status: 'done')
    expect(panel['open']).to be_nil
    expect(panel.text).to include('It replaces the current description.')
  end

  it 'never runs pasted code' do
    paste(%(<script>alert(1)</script> <img src=x onerror=alert(2)> [x](javascript:alert(3)) </textarea><b>Hi</b>))
    get application_path(application)

    html = Nokogiri::HTML5(response.body)
    expect(html.css('.markdown script, .markdown img, .markdown [onerror], a[href^=javascript]')).to be_empty
  end

  it "is not possible for another user's application, and is limited per minute" do
    theirs = create(:application)
    paste('Mine now', to: theirs)
    expect(response).to have_http_status(:not_found)
    expect(saved(theirs).description).to be_nil

    31.times { paste('') }
    expect(flash[:alert]).to include('Too many requests')
  end
end
