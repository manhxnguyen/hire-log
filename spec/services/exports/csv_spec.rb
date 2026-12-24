RSpec.describe Exports::Csv do
  let(:user) { create(:user) }

  def text = described_class.call(Exports::Source.new(create(:export, user:, filters: { range: 'all' })))

  def rows = CSV.parse(text.delete_prefix(described_class::BOM), headers: true)

  it 'has a row per application, with readable values' do
    company = create(:company, user:, name: 'Công ty Ánh Dương')
    create(:application, user:, company:, title: 'Kỹ sư Ruby, "senior"', status: 'interviewing', location_type: 'remote',
                         applied_at: '2026-03-04', salary_min: 1000, salary_max: 2000.5, asked_referral: true, notes: "Line 1\nLine 2")

    expect(text).to start_with("\xEF\xBB\xBFJob title,Company,Status,")
    expect(rows.size).to eq(1)
    expect(rows.first.to_h).to include(
      'Job title' => 'Kỹ sư Ruby, "senior"', 'Company' => 'Công ty Ánh Dương', 'Status' => 'Interviewing', 'Workplace' => 'Remote',
      'Applied on' => '2026-03-04', 'Minimum salary' => '1000', 'Maximum salary' => '2000.5', 'Asked for a referral' => 'Yes', 'Notes' => "Line 1\nLine 2"
    )
  end

  it 'only has headers when nothing matches' do
    expect(text.lines.size).to eq(1)
    expect(rows).to be_empty
  end

  it "is in the user's language and time zone" do
    create(:application, user:, status: 'applied').update_columns(last_activity_at: Time.utc(2026, 1, 1, 20))

    I18n.with_locale(:vi) do
      Time.use_zone('Asia/Ho_Chi_Minh') do
        expect(rows.headers.first).to eq('Vị trí')
        expect(rows.headers).to include('Ngày thêm')
        expect(text).to include('Đã ứng tuyển', '2026-01-02 03:00')
      end
    end
  end

  # CSV injection: spreadsheets would run these cells.
  [ '=HYPERLINK("https://evil.test")', '+1+1', '-1+1', '@SUM(A1)', "\t=1+1", "\r=1+1", ' =1+1' ].each do |formula|
    it "makes #{formula.inspect} harmless" do
      expect(described_class.safe(formula)).to eq("'#{formula}")
    end
  end

  it 'makes formulas harmless in every text a user or a job page can fill in' do
    company = create(:company, user:, name: '=1+2')
    create(:application, user:, company:, title: '=1+1', notes: '@SUM(A1)')

    expect(rows.first.to_h).to include('Job title' => "'=1+1", 'Company' => "'=1+2", 'Notes' => "'@SUM(A1)")
  end

  it 'leaves other values alone' do
    expect([ 'a=b', 'C++', 12, nil ].map { described_class.safe(it) }).to eq([ 'a=b', 'C++', 12, nil ])
  end
end
