RSpec.describe 'Interview rounds' do
  let(:user) { create(:user, time_zone: 'Asia/Bangkok') }
  let(:application) { create(:application, :with_company, user:) }
  let(:round) { create(:interview_round, application:, name: 'Pairing') }

  before { sign_in user }

  def add(**params) = post(application_interview_rounds_path(application), params: { interview_round: params })

  def change_round(**params) = patch(application_interview_round_path(application, round), params: { interview_round: params })

  def interviewer_ids(round_id = round.id) = InterviewRoundContact.where(interview_round_id: round_id).pluck(:contact_id)

  def last_activity = Application.where(id: application.id).pick(:last_activity_at)

  describe 'the application page' do
    it 'lists the rounds in order, with their interviewers and times in the user\'s zone' do
      create(:interview_round, application:, position: 2, name: 'Second', outcome: 'passed')
      first = create(:interview_round, application:, position: 1, name: 'First', scheduled_at: '2026-03-02 03:00 UTC')
      create_list(:interview_round_contact, 2, interview_round: first)

      get application_path(application)

      expect(response.body).to match(/Round 1 · First.*Contact \d+.*Round 2 · Second/m)
      expect(response.body).to include('2026-03-02T10:00:00+07:00', 'Passed', 'Not scheduled')
    end
  end

  describe 'GET new and edit' do
    it 'opens the form on the application page with the next number' do
      round

      get new_application_interview_round_path(application)

      form = Nokogiri::HTML5(response.body).at_css('turbo-frame#interview_rounds form[action$="/interview_rounds"]')
      expect(form.at_css('[name="interview_round[position]"]')['value']).to eq('2')
      expect(response.body).to include('Round 1 · Pairing')
    end

    it 'opens an existing round in place, with its interviewers ticked' do
      link = create(:interview_round_contact, interview_round: round)
      create(:contact, user:)
      create(:interview_round, application:)

      get edit_application_interview_round_path(application, round)

      form = Nokogiri::HTML5(response.body).at_css("#interview_round_#{round.id} form")
      expect(form.at_css('[name="interview_round[name]"]')['value']).to eq('Pairing')
      expect(form.css('input[type=checkbox][checked]').pluck('value')).to eq([ link.contact_id.to_s ])
    end
  end

  describe 'POST' do
    it 'adds a round with picked and new interviewers' do
      contact = create(:contact, user:)

      expect do
        add(name: ' Pairing ', scheduled_at: '2026-03-02T10:00', interview_type: 'technical', outcome: 'pending', notes: '**Prep**',
            interviewer_ids: [ '', contact.id ], new_interviewer: 'Jane Doe', application_id: 0)
      end.to change(InterviewRound, :count).by(1).and change(Contact, :count).by(1)

      expect(response).to redirect_to(application)
      saved = InterviewRound.last
      expect(saved).to have_attributes(application_id: application.id, position: 1, name: 'Pairing', interview_type: 'technical', notes: '**Prep**')
      expect(saved.scheduled_at).to eq(Time.utc(2026, 3, 2, 3))
      jane = Contact.last
      expect(jane).to have_attributes(name: 'Jane Doe', role: 'interviewer', user_id: user.id, company_id: application.company_id)
      expect(interviewer_ids(saved.id)).to contain_exactly(contact.id, jane.id)
    end

    it 'refuses bad input without leaving anything behind' do
      theirs = create(:contact, name: 'Their contact')
      before = last_activity

      [ { interview_type: 'bogus' }, { outcome: 'bogus' }, { position: '0' }, { name: 'a' * 201 }, { new_interviewer: 'a' * 201 },
        { new_interviewer: 'Jane', interviewer_ids: [ theirs.id ] }, { interviewer_ids: [ '99999999999999999999' ] } ].each do |params|
        expect { add(**params) }.to not_change(InterviewRound, :count).and(not_change(Contact, :count)).and(not_change(InterviewRoundContact, :count))
        expect(response).to have_http_status(:unprocessable_content), "failed for #{params}"
        expect(response.body).to include('error_explanation')
        expect(response.body).not_to include('Their contact')
      end
      expect(last_activity).to eq(before)
    end

    it 'keeps what was typed and ticked when something is wrong' do
      contact = create(:contact, user:)

      add(name: 'Pairing', position: '0', interviewer_ids: [ contact.id ], new_interviewer: 'Jane')

      form = Nokogiri::HTML5(response.body).at_css('turbo-frame#interview_rounds form[action$="/interview_rounds"]')
      expect(form.at_css('[name="interview_round[name]"]')['value']).to eq('Pairing')
      expect(form.at_css('[name="interview_round[new_interviewer]"]')['value']).to eq('Jane')
      expect(form.css('input[type=checkbox][checked]').pluck('value')).to eq([ contact.id.to_s ])
    end
  end

  describe 'PATCH' do
    it 'changes the round and replaces its interviewers' do
      kept, dropped = create_list(:interview_round_contact, 2, interview_round: round).map(&:contact_id)
      added = create(:contact, user:).id

      change_round(outcome: 'passed', interviewer_ids: [ '', kept, added ])

      expect(response).to redirect_to(application)
      expect(InterviewRound.where(id: round.id).pick(:outcome)).to eq('passed')
      expect(interviewer_ids).to contain_exactly(kept, added)
      expect(Contact.exists?(dropped)).to be(true)
    end

    it 'can clear the interviewers, and leaves them alone when they are not sent' do
      create(:interview_round_contact, interview_round: round)

      change_round(outcome: 'failed')
      expect(interviewer_ids.size).to eq(1)

      change_round(interviewer_ids: [ '' ])
      expect(interviewer_ids).to be_empty
    end

    it 'shows the errors in place and changes nothing' do
      link = create(:interview_round_contact, interview_round: round)
      create(:interview_round, application:)

      change_round(name: 'Changed', interviewer_ids: [ create(:contact).id ])

      expect(response).to have_http_status(:unprocessable_content)
      expect(Nokogiri::HTML5(response.body).at_css("#interview_round_#{round.id} #error_explanation")).to be_present
      expect(InterviewRound.where(id: round.id).pick(:name)).to eq('Pairing')
      expect(interviewer_ids).to eq([ link.contact_id ])
    end
  end

  it "moves the application's last activity on every change" do
    round
    [ -> { add(name: 'New') }, -> { change_round(interviewer_ids: [ create(:contact, user:).id ]) },
      -> { delete application_interview_round_path(application, round) } ].each do |request|
      Application.where(id: application.id).update_all(last_activity_at: 1.day.ago)
      request.call
      expect(last_activity).to be_within(1.minute).of(Time.current)
    end
  end

  it 'deletes a round' do
    round

    expect { delete application_interview_round_path(application, round) }.to change(InterviewRound, :count).by(-1)
    expect(response).to redirect_to(application)
  end

  it "never reaches another user's rounds, directly or through an own application" do
    theirs = create(:interview_round, name: 'Theirs')

    [ theirs.application_id, application.id ].each do |parent_id|
      [ -> { get edit_application_interview_round_path(parent_id, theirs) },
        -> { patch application_interview_round_path(parent_id, theirs), params: { interview_round: { name: 'Hacked' } } },
        -> { delete application_interview_round_path(parent_id, theirs) } ].each do |request|
        request.call
        expect(response).to have_http_status(:not_found)
      end
    end
    get new_application_interview_round_path(theirs.application_id)
    expect(response).to have_http_status(:not_found)
    post application_interview_rounds_path(theirs.application_id), params: { interview_round: { name: 'Mine' } }
    expect(response).to have_http_status(:not_found)

    expect(InterviewRound.pluck(:name)).to eq([ 'Theirs' ])
  end

  describe 'malicious content' do
    include_context 'with malicious user content'

    let(:record) do
      create(:interview_round, application:, name: name_payload, notes: notes_payload).tap do
        create(:interview_round_contact, interview_round: it, contact: create(:contact, user:, name: name_payload))
      end
    end

    it_behaves_like('a page that escapes user content') { let(:path) { application_path(application) } }
    it_behaves_like('a page that escapes user content') { let(:path) { edit_application_interview_round_path(application, record) } }
  end

  it 'shows the form again when the name of a new interviewer is too long' do
    sign_in user
    post application_interview_rounds_path(application), params: { interview_round: { position: 1, new_interviewer: 'x' * 201 } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(InterviewRound.count).to eq(0)
  end
end
