RSpec.describe Search::Applications do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  def add(title, **attributes) = create(:application, user:, title:, **attributes)

  def search(query, **) = described_class.call(user:, query:, **).map(&:title)

  it 'looks in the title, company, description and notes, best match first' do
    add('In the notes', notes: 'Friend works with Kafka')
    add('In the description', description: 'We use Kafka.')
    add('Kafka Engineer')
    add('At the company', company: create(:company, user:, name: 'Kafka GmbH'))
    add('Nowhere')

    results = search('kafka')
    expect(results.first(2)).to contain_exactly('Kafka Engineer', 'At the company')
    expect(results.drop(2)).to eq([ 'In the description', 'In the notes' ])
  end

  it 'needs every word, in any form, and accepts the start of a word' do
    add('Senior Rails Engineer', description: 'Managing deployments, React/Node, CI/CD, List<String>')
    add('Senior Designer')

    [ 'rails senior', 'engin', 'enginee', 'deployment', 'manage deploy', 'node', 'react/node', 'cd', 'string', 'list<string>', 'RAILS' ].each do |query|
      expect(search(query)).to eq([ 'Senior Rails Engineer' ]), query
    end
    expect(search('rails designer')).to be_empty
  end

  it 'works with Vietnamese text' do
    add('Kỹ sư phần mềm', notes: 'Phỏng vấn ở Hà Nội')

    expect(search('kỹ sư')).to eq([ 'Kỹ sư phần mềm' ])
    expect(search('hà nội')).to eq([ 'Kỹ sư phần mềm' ])
  end

  it 'treats special characters as text' do
    add('Rails Engineer')

    [ "rails'", 'rails:*', '(rails', 'rails &', 'rails | designer', '!rails', "rails'; DROP TABLE users; --", '\\', '%', '&', "rails\0", "\xFF", 'the',
      ' ', '', nil, { a: 1 }, 'a' * 5000 ].each do |query|
      expect { search(query) }.not_to raise_error
    end
    expect(search("rails'")).to eq([ 'Rails Engineer' ])
    expect(search("rails\0")).to eq([ 'Rails Engineer' ])
    expect(search('rails | designer')).to be_empty
    [ '%', '', nil, 'the' ].each { |query| expect(search(query)).to be_empty }
  end

  it "never returns another user's applications, whatever the scope" do
    theirs = create(:application, title: 'Rails for them', notes: 'rails')

    expect(search('rails')).to be_empty
    expect(described_class.excerpts(user:, query: 'rails', applications: [ theirs ])).to be_empty
  end

  it 'stays within the scope' do
    add('Rails one', status: 'offer')
    add('Rails two')

    expect(search('rails', scope: Application.where(status: 'offer'))).to eq([ 'Rails one' ])
  end

  describe 'after a change' do
    it 'finds the new words and not the old ones' do
      application = add('Rails Engineer')
      application.update!(title: 'Go Engineer', notes: 'Remote')

      expect(search('rails')).to be_empty
      expect(search('go remote')).to eq([ 'Go Engineer' ])
    end

    it 'follows the name of the company' do
      company = create(:company, user:, name: 'Acme')
      add('Engineer', company:)

      perform_enqueued_jobs { Company.find(company.id).update!(name: 'Globex') }
      expect(search('acme')).to be_empty
      expect(search('globex')).to eq(%w[Engineer])

      perform_enqueued_jobs { Company.find(company.id).destroy! }
      expect(search('globex')).to be_empty
    end

    it 'takes the longest texts' do
      words = Array.new(20_000) { SecureRandom.alphanumeric(4) }.join(' ')

      expect { add('Long', description: words.first(100_000), notes: words.last(20_000)) }.not_to raise_error
      expect { add('Long too', description: Array.new(50_000) { rand(0x4e00..0x9fff).chr('UTF-8') }.join(' ').first(100_000)) }.not_to raise_error
    end
  end

  describe '.excerpts' do
    def excerpt(query, **attributes)
      application = add('Rails Engineer', **attributes)
      described_class.excerpts(user:, query:, applications: [ application ])[application.id]
    end

    it 'shows the words around a match in the description or notes, without Markdown' do
      parts = excerpt('kafka', description: "#{'Filler text. ' * 100}\n\n- We run **Kafka** and `Redis`\n\n#{'More text. ' * 100}")

      expect(parts.select(&:last)).to eq([ [ 'Kafka', true ] ])
      expect(parts.map(&:first).join).to include('We run Kafka and Redis').and(satisfy { it.length < 300 })
      expect(excerpt('hanoi', notes: 'Office in Hanoi')).to eq([ [ 'Office in ', false ], [ 'Hanoi', true ] ])
    end

    it 'is missing when only the title matches' do
      expect(excerpt('rails', description: 'Something else')).to be_nil
      expect(excerpt('rails')).to be_nil
    end
  end
end
