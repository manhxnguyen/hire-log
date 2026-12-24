RSpec.describe 'Pasting a job URL' do
  let(:user) { create(:user) }

  before { sign_in user }

  def paste(url) = post(application_imports_path, params: { url: })

  it 'requires sign-in' do
    delete session_path

    expect { paste('https://acme.com/jobs/1') }.not_to change(Application, :count)
    expect(response).to redirect_to(new_session_path)
  end

  it 'offers the form in the navbar, on the dashboard and on an empty list' do
    { root_path => 'dashboard_import', applications_path => 'empty_import', new_application_path => 'new_import' }.each do |path, id|
      get path
      expect(Nokogiri::HTML5(response.body).css("form##{id}, form#navbar_import").size).to eq(2)
    end
  end

  it 'opens the new application, named after the site until its title is known' do
    paste('https://jobs.lever.co/acme/42')

    expect(response).to redirect_to(Application.last)
    follow_redirect!
    expect(response.body).to include('Job saved.', 'Job at jobs.lever.co', 'Waiting', 'Reading the job page.')
    expect(response.body).not_to include('Retry')

    get applications_path
    expect(response.body).to include('Job at jobs.lever.co', 'Waiting')
    get edit_application_path(Application.last)
    expect(response.body).to include('Edit Job at jobs.lever.co')
  end

  it 'opens the existing application for a duplicate, with a warning' do
    existing = create(:application, user:, source_url: 'https://jobs.lever.co/acme/42')

    expect { paste('https://jobs.lever.co/acme/42?utm_source=x') }.not_to change(Application, :count)

    expect(response).to redirect_to(existing)
    follow_redirect!
    expect(response.body).to include('You already saved this job.', 'alert-warning')
  end

  it 'goes back with an error for anything that is not a web address' do
    [ 'javascript:alert(1)', '', { a: 1 }, [ 'x' ] ].each do |url|
      post application_imports_path, params: { url: }, headers: { 'Referer' => applications_url }
      expect(response).to redirect_to(applications_path)
      expect(flash[:alert]).to eq('That is not a valid web address.')
    end
    expect(Application.count).to eq(0)
  end

  it 'limits how many URLs a user can submit per minute' do
    30.times { paste('nope') }
    paste('https://acme.com/jobs/1')

    expect(flash[:alert]).to include('Too many requests')
    expect(Application.count).to eq(0)
  end

  describe 'a URL typed in the application form' do
    it 'is refused when another application has it' do
      create(:application, user:, source_url: 'https://acme.com/jobs/1')

      expect { post applications_path, params: { application: { title: 'Dev', source_url: 'http://acme.com/jobs/1/?ref=x' } } }
        .not_to change(Application, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('is already saved in another of your applications')
    end

    it 'can stay the same, change or be removed' do
      application = create(:application, user:, source_url: 'https://acme.com/jobs/1')

      { 'https://acme.com/jobs/1?ref=x' => 'https://acme.com/jobs/1', 'https://acme.com/jobs/2' => 'https://acme.com/jobs/2', '' => nil }.each do |url, normalized|
        patch application_path(application), params: { application: { source_url: url } }
        expect(response).to redirect_to(application)
        expect(Application.where(id: application.id).pick(:normalized_url)).to eq(normalized)
      end
    end
  end

  describe 'retrying' do
    def imported(status, **) = create(:application, user:, title: nil, source_url: 'https://acme.com/jobs/1', extraction_status: status, **)

    it 'offers a retry when the page could not be read, and queues it once' do
      application = imported('needs_review', extraction_error: 'unavailable')
      get application_path(application)
      expect(response.body).to include('Needs manual import', 'no job details in a format Hirelog can read yet', 'Retry')

      expect { 2.times { post application_extraction_path(application) } }.to have_enqueued_job(JobExtractionJob).once
      expect(response).to redirect_to(application)
      expect(Application.where(id: application.id).pick(:extraction_status, :extraction_error)).to eq([ 'pending', nil ])
    end

    it 'can restart a run that got stuck, but not one that is done' do
      stuck = travel_to(10.minutes.ago) { imported('processing') }
      expect { post application_extraction_path(stuck) }.to have_enqueued_job(JobExtractionJob)

      done = create(:application, user:, extraction_status: 'done')
      expect { post application_extraction_path(done) }.not_to have_enqueued_job(JobExtractionJob)
    end

    it "is not possible for another user's application" do
      theirs = create(:application, extraction_status: 'failed')

      expect { post application_extraction_path(theirs) }.not_to have_enqueued_job(JobExtractionJob)
      expect(response).to have_http_status(:not_found)
    end

    it 'is settled by filling in the details by hand' do
      application = imported('needs_review', extraction_error: 'unavailable')
      state = -> { Application.where(id: application.id).pick(:extraction_status, :extraction_error) }

      patch application_path(application), params: { application: { status: 'applied', title: '' } }
      expect(state.call).to eq(%w[needs_review unavailable])

      patch application_path(application), params: { application: { title: 'Rails Engineer' } }
      expect(state.call).to eq([ 'done', nil ])
    end
  end
end
