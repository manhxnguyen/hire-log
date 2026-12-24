RSpec.describe Applications::Filter do
  let(:user) { create(:user) }

  # Titles of the applications a filter returns, in order.
  def titles(**params)
    filter(**params).results.map(&:title)
  end

  def filter(**params)
    described_class.from_params(user, ActionController::Parameters.new(params))
  end

  def add(title, **attributes) = create(:application, user:, title:, **attributes)

  it "only returns the user's own applications" do
    create(:application)

    expect(titles(range: 'all')).to be_empty
  end

  describe 'field filters' do
    it 'filters by one or more statuses' do
      %w[wishlist applied offer].each { add(it, status: it) }

      expect(titles(status: %w[applied])).to eq(%w[applied])
      expect(titles(status: %w[applied offer])).to match_array(%w[applied offer])
    end

    it 'filters by company, and ignores a company of another user' do
      company = create(:company, user:)
      add('Here', company:)
      add('Elsewhere')

      expect(titles(company_id: company.id.to_s)).to eq(%w[Here])
      expect(titles(company_id: create(:company).id.to_s)).to match_array(%w[Here Elsewhere])
    end

    {
      location_type: %w[remote onsite], employment_type: %w[full_time contract],
      source: %w[linkedin referral]
    }.each do |attribute, (wanted, other)|
      it "filters by #{attribute}" do
        add('Wanted', attribute => wanted)
        add('Other', attribute => other)

        expect(titles(attribute => wanted)).to eq(%w[Wanted])
      end
    end

    it 'finds applications that need a manual import' do
      add('Blocked site', extraction_status: 'needs_review')
      add('By hand')

      expect(titles(extraction: 'needs_review')).to eq([ 'Blocked site' ])
    end

    it 'combines filters' do
      add('Both', status: 'offer', location_type: 'remote')
      add('Status only', status: 'offer')
      add('Place only', location_type: 'remote')

      expect(titles(status: %w[offer], location_type: 'remote')).to eq(%w[Both])
    end
  end

  describe 'date range' do
    around { |example| Time.use_zone('Asia/Ho_Chi_Minh') { example.run } }
    before { travel_to Time.zone.local(2026, 6, 30, 12) }

    it 'defaults to the last 30 days by applied date' do
      add('First day', applied_at: '2026-05-31')
      add('Day before', applied_at: '2026-05-30')

      expect(titles).to eq([ 'First day' ])
    end

    it 'offers 7 days, 90 days and all time' do
      { 'Week' => 7, 'Quarter' => 90, 'Old' => 91 }.each { |title, days| add(title, applied_at: Date.current - days) }

      expect(titles(range: '7d')).to match_array(%w[Week])
      expect(titles(range: '90d')).to match_array(%w[Week Quarter])
      expect(titles(range: 'all')).to match_array(%w[Week Quarter Old])
    end

    it "uses the day it was added, in the user's time zone, when there is no applied date" do
      # 2026-06-09 17:30 UTC is already June 10 in Ho Chi Minh City.
      add('June 10', created_at: Time.utc(2026, 6, 9, 17, 30))
      add('June 9', created_at: Time.utc(2026, 6, 9, 16, 30))

      expect(titles(range: 'custom', from: '2026-06-10', to: '2026-06-10')).to eq([ 'June 10' ])
      expect(titles(range: 'custom', from: '2026-06-09', to: '2026-06-09')).to eq([ 'June 9' ])
    end

    it 'can use the last activity instead' do
      add('Applied long ago, active now', applied_at: '2026-01-01')
      travel_to(60.days.ago) { add('Quiet', applied_at: '2026-06-29') }

      expect(titles).to eq(%w[Quiet])
      expect(titles(date_basis: 'activity')).to eq([ 'Applied long ago, active now' ])
    end

    it 'includes both custom days, accepts open ends and swapped dates' do
      [ 10, 11, 12, 13 ].each { |day| add("June #{day}", applied_at: "2026-06-#{day}") }

      expect(titles(range: 'custom', from: '2026-06-11', to: '2026-06-12')).to match_array([ 'June 11', 'June 12' ])
      expect(titles(range: 'custom', from: '2026-06-12', to: '2026-06-11')).to match_array([ 'June 11', 'June 12' ])
      expect(titles(range: 'custom', from: '2026-06-13')).to eq([ 'June 13' ])
      expect(titles(range: 'custom', to: '2026-06-10')).to eq([ 'June 10' ])
      expect(titles(range: 'custom').size).to eq(4)
    end
  end

  describe 'sorting' do
    it 'puts the latest activity first by default' do
      travel_to(1.hour.ago) { add('Older') }
      add('Newer')

      expect(titles).to eq(%w[Newer Older])
      expect(titles(direction: 'asc')).to eq(%w[Older Newer])
    end

    it 'sorts titles without regard to case' do
      %w[beta Alpha Gamma].each { add(it) }

      expect(titles(sort: 'title')).to eq(%w[Alpha beta Gamma])
      expect(titles(sort: 'title', direction: 'desc')).to eq(%w[Gamma beta Alpha])
    end

    it 'sorts statuses in pipeline order, not alphabetically' do
      %w[offer applied wishlist].each { add(it, status: it) }

      expect(titles(sort: 'status')).to eq(%w[wishlist applied offer])
      expect(titles(sort: 'status', direction: 'desc')).to eq(%w[offer applied wishlist])
    end

    it 'keeps empty companies and dates last in both directions' do
      add('None')
      add('Acme', company: create(:company, user:, name: 'Acme'), applied_at: Date.current - 2)
      add('Zeta', company: create(:company, user:, name: 'Zeta'), applied_at: Date.current - 1)

      expect(titles(sort: 'company')).to eq(%w[Acme Zeta None])
      expect(titles(sort: 'company', direction: 'desc')).to eq(%w[Zeta Acme None])
      expect(titles(sort: 'applied_at')).to eq(%w[Zeta Acme None])
      expect(titles(sort: 'applied_at', direction: 'asc')).to eq(%w[Acme Zeta None])
    end
  end

  describe 'untrusted params' do
    it 'falls back to the defaults and never puts them in the SQL' do
      injection = "title; DROP TABLE applications--"
      names = %i[company_id employment_type location_type source extraction date_basis range from to sort direction]
      hostile = filter(status: [ injection ], **names.index_with { injection })

      expect(hostile.to_params).to eq({})
      expect(hostile.results.to_sql).not_to include('DROP')
      expect(hostile.results.to_sql).to eq(filter.results.to_sql)
    end

    it 'survives values of the wrong shape' do
      add('Job')

      [ { status: 'applied' }, { status: { a: 'b' } }, { sort: %w[title] }, { range: { a: 'b' } }, { company_id: '9' * 40 }, { company_id: [ '1' ] },
        { range: 'custom', from: '2026-02-31', to: 'soon' }, { range: 'custom', from: '0000-01-01', to: '9999-12-31' } ].each do |params|
        expect(titles(**params)).to eq(%w[Job]), "failed for #{params}"
      end
    end
  end

  describe '#to_params' do
    it 'leaves the defaults out and applies overrides' do
      current = filter(status: %w[offer], range: '30d', sort: 'title', direction: 'asc', source: '')

      expect(current.to_params).to eq(status: %w[offer], sort: 'title')
      expect(current.to_params(sort: 'title', direction: 'desc')).to eq(status: %w[offer], sort: 'title', direction: 'desc')
    end

    it 'knows whether anything is filtered' do
      expect(filter(sort: 'title')).not_to be_active
      expect(filter(range: 'all')).to be_active
    end
  end

  describe 'with a search' do
    it 'looks at all dates, best match first, and combines with the other filters' do
      add('Notes only', notes: 'Rails')
      add('Rails old', applied_at: 1.year.ago, status: 'offer')

      expect(titles(q: 'rails')).to eq([ 'Rails old', 'Notes only' ])
      expect(titles(q: 'rails', range: '30d')).to eq([ 'Notes only' ])
      expect(titles(q: 'rails', status: %w[offer])).to eq([ 'Rails old' ])
      expect(titles(q: 'rails', sort: 'title')).to eq([ 'Notes only', 'Rails old' ])
    end

    it 'puts only what differs from its own defaults in the URL' do
      expect(filter(q: ' rails ', range: 'all', sort: 'relevance').to_params).to eq(q: 'rails')
      expect(filter(q: 'rails', range: '30d').to_params).to eq(q: 'rails', range: '30d')
      expect(filter(q: 'rails')).to be_active
    end

    it 'is ignored when blank or malformed' do
      [ '', '  ', [ 'rails' ], { a: 'rails' } ].each { |q| expect(filter(q:, sort: 'relevance').to_params).to be_empty }
    end
  end
end
