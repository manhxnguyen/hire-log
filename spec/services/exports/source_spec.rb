RSpec.describe Exports::Source do
  let(:user) { create(:user) }

  def source(**filters) = described_class.new(create(:export, user:, filters:))

  def titles(source) = source.each.map(&:title)

  it 'has the applications of the filtered list, in its order, over several batches' do
    stub_const("#{described_class}::BATCH_SIZE", 2)
    %w[Banana Cherry Apple Date Elder].each { create(:application, user:, title: it) }
    create(:application, user:, title: 'Hidden', status: 'rejected')
    create(:application, title: 'Theirs')
    filters = { status: %w[wishlist applied], sort: 'title', direction: 'desc' }

    expect(titles(source(**filters))).to eq(%w[Elder Date Cherry Banana Apple])
    expect(titles(source(**filters))).to eq(Applications::Filter.new(user, filters).results.map(&:title))
    expect(source(**filters).count).to eq(5)
  end

  it 'uses the last 30 days by default, like the list' do
    create(:application, user:, title: 'Recent')
    create(:application, user:, title: 'Old', applied_at: 60.days.ago)

    expect(titles(source)).to eq(%w[Recent])
    expect(titles(source(range: 'all'))).to match_array(%w[Recent Old])
  end

  it 'has the results of a search' do
    create(:application, user:, title: 'Kotlin developer')
    create(:application, user:, title: 'Ruby developer')

    expect(titles(source(q: 'kotlin'))).to eq([ 'Kotlin developer' ])
  end

  it "ignores another user's company in the saved filter" do
    company = create(:company)
    create(:application, user: company.user, company:, title: 'Theirs')
    create(:application, user:, title: 'Mine')

    expect(titles(source(company_id: company.id.to_s))).to eq(%w[Mine])
  end

  it 'describes the filters' do
    company = create(:company, user:, name: 'Acme')
    summary = source(q: 'ruby', status: %w[applied offer], company_id: company.id.to_s, location_type: 'remote',
                     range: 'custom', from: '2026-01-02').summary

    expect(summary).to eq([ %w[Search ruby], [ 'Status', 'Applied, Offer' ], %w[Company Acme], [ 'Workplace', 'Remote' ],
                            [ 'Period', "#{I18n.l(Date.new(2026, 1, 2))} – … (by applied date)" ] ])
  end
end
