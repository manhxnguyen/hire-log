RSpec.describe Applications::Save do
  let(:user) { create(:user) }

  def call(application, params)
    described_class.call(application, ActionController::Parameters.new(params).permit!)
  end

  it 'reuses a company by name, whatever the legal form' do
    company = create(:company, user:, name: 'Acme')
    application = user.applications.new

    expect { call(application, title: 'Dev', company_name: 'ACME Inc.') }.not_to change(Company, :count)
    expect(application.company_id).to eq(company.id)
  end

  it "creates a company of the user's own when the name is new to them" do
    create(:company, name: 'Acme') # another user's

    expect(call(user.applications.new, title: 'Dev', company_name: 'Acme')).to be(true)
    expect(Company.find(Application.last.company_id).user_id).to eq(user.id)
  end

  it 'saves nothing, not even the company, when the form is invalid' do
    expect { expect(call(user.applications.new, title: '', company_name: 'Acme')).to be(false) }.not_to change(Company, :count)
  end

  it 'unlinks the company when the name is cleared, and keeps it when the field is absent' do
    application = create(:application, :with_company, user:)

    call(application, title: 'Dev')
    expect(application.company_id).to be_present

    call(application, company_name: '')
    expect(application.company_id).to be_nil
  end

  describe 'fields edited by the user' do
    let(:application) { create(:application, user:, title: 'Dev', description: "Line 1\nLine 2", salary_min: 100) }

    it 'remembers only the extractable fields that really changed' do
      call(application, title: 'Dev', description: "Line 1\r\nLine 2", salary_min: '100.00', notes: 'Mine', location_type: '', source: 'referral')

      expect(Application.where(id: application.id).pick(:user_edited_fields)).to eq(%w[source])
    end

    it 'adds up over several edits without duplicates' do
      call(application, title: 'Senior Dev')
      call(application, title: 'Staff Dev', company_name: 'Acme')

      expect(Application.where(id: application.id).pick(:user_edited_fields)).to match_array(%w[title company_id])
    end
  end
end
