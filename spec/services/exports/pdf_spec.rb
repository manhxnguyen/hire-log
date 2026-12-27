# Skipped while the pdf-reader gem is commented out in the Gemfile (CVE-2026-159134)
RSpec.describe Exports::Pdf, skip: 'needs a PDF text reader' do
  let(:user) { create(:user) }

  def reader(**filters)
    PDF::Reader.new(StringIO.new(described_class.call(Exports::Source.new(create(:export, user:, filters: { range: 'all', **filters })))))
  end

  def text(...) = reader(...).pages.map(&:text).join("\n").squish

  it 'lists the applications with their interview rounds' do
    application = create(:application, user:, title: 'Kỹ sư Ruby', status: 'interviewing', company: create(:company, user:, name: 'Ánh Dương'))
    round = create(:interview_round, application:, name: 'System design', outcome: 'passed', notes: 'Asked about caching')
    create(:interview_round_contact, interview_round: round, contact: create(:contact, user:, name: 'Nguyễn Ước'))
    create(:application, user:, title: 'Platform engineer')

    expect(text).to include('Job applications', '2 applications', 'Kỹ sư Ruby', 'Ánh Dương', 'Interviewing', 'System design', 'Passed',
                            'Interviewers: Nguyễn Ước', 'Asked about caching', 'Platform engineer', '1 / 1')
  end

  it 'only has the filtered applications, and says which filters were used' do
    create(:application, user:, title: 'Kept', status: 'offer')
    create(:application, user:, title: 'Dropped', status: 'applied')

    expect(text(status: %w[offer])).to include('Kept', 'Status: Offer').and(not_include('Dropped'))
  end

  it 'can be empty' do
    expect(text).to include('0 applications')
  end

  it 'copes with very long and odd text, over several pages and batches' do
    stub_const('Exports::Source::BATCH_SIZE', 10)
    25.times { create(:application, user:, title: "Job #{it} #{'W' * 200}") }
    application = create(:application, user:, title: "Nul \u0001 emoji 🎉 日本 #{'long ' * 40}")
    create(:interview_round, application:, notes: "word\n" * 4000)

    pdf = reader

    expect(pdf.page_count).to be > 1
    expect(pdf.pages.map(&:text).join).to include('Job 0', 'Job 24', 'emoji')
  end
end
