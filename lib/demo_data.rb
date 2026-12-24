# A demo user with about as many applications as a long job search has, to try the app and to check
# its speed (bin/rails demo:create). All names are made up. The same data every time, except that
# the dates end today. Writes in bulk, without callbacks.
class DemoData
  EMAIL = 'demo@example.com'.freeze
  PASSWORD = 'demo-password-123'.freeze # known to everybody: never for production

  ROLES = [ 'Backend Engineer', 'Frontend Engineer', 'Full-stack Developer', 'Platform Engineer', 'Site Reliability Engineer',
            'Data Engineer', 'Mobile Developer', 'Engineering Manager', 'QA Engineer', 'Security Engineer' ].freeze
  LEVELS = [ 'Junior', '', 'Senior', 'Staff', 'Lead' ].freeze
  SKILLS = %w[Ruby Rails PostgreSQL TypeScript React Go Kubernetes AWS GraphQL Python Terraform Redis Kafka Elixir].freeze
  COMPANY_STARTS = %w[Blue Bright Clear Cloud Deep Green North Open Quick Red Silver Solid Swift True Wild].freeze
  COMPANY_ENDS = %w[Bridge Field Forge Harbor Labs Leaf Logic Peak Point River Stack Stone Tide Wave Works].freeze
  FIRST_NAMES = %w[Alex An Bao Casey Dana Hanh Jordan Kim Lam Minh Morgan Riley Robin Sam Thu].freeze
  LAST_NAMES = %w[Baker Carter Dang Hill Hoang Le Lopez Moore Ngo Nguyen Patel Pham Reed Tran Young].freeze
  # How applications end up, with how often, and the statuses they went through.
  PATHS = {
    %w[wishlist] => 10, %w[wishlist applied] => 30, %w[applied rejected] => 25, %w[applied ghosted] => 15,
    %w[applied screening] => 5, %w[applied screening rejected] => 6, %w[applied screening interviewing] => 3,
    %w[applied screening interviewing rejected] => 3, %w[applied screening interviewing offer] => 1,
    %w[applied screening interviewing offer accepted] => 1, %w[applied withdrawn] => 1
  }.freeze
  DAYS = 180

  def self.create(...) = new(...).create

  def initialize(applications: 1000, contacts: 120)
    raise 'The demo user has a public password: not in this environment.' unless Rails.env.local?

    @application_count = applications
    @contact_count = contacts
    @random = Random.new(1)
    @now = Time.current
  end

  # Replaces an earlier demo user. Returns the new one.
  def create
    User.transaction do
      if (old = User.find_by(email_address: EMAIL))
        AccountDestroyJob.perform_now(old.id)
      end
      @user = User.create!(email_address: EMAIL, password: PASSWORD, name: 'Demo User')
      create_companies
      create_contacts
      create_applications
      create_interviews
      @user.applications.reindex
    end
    @user
  end

  private

  def pick(list) = list.sample(random: @random)

  def chance(percent) = @random.rand(100) < percent

  # Returns the new ids, in the order of the rows.
  def insert(model, rows, timestamps: true)
    rows = rows.map { { created_at: @now, updated_at: @now, **it } } if timestamps
    rows.each_slice(500).flat_map { model.insert_all!(it, returning: :id).rows.flatten }
  end

  def create_companies
    names = COMPANY_STARTS.product(COMPANY_ENDS).map(&:join).shuffle(random: @random)
    @companies = insert(Company, names.map do |name|
      { user_id: @user.id, name:, normalized_name: Company.normalize_name(name), website: "https://#{name.downcase}.example",
        domain: "#{name.downcase}.example", rating: (@random.rand(1..5) if chance(30)) }
    end)
  end

  def create_contacts
    @contacts = insert(Contact, Array.new(@contact_count) do |i|
      { user_id: @user.id, company_id: pick(@companies), name: "#{pick(FIRST_NAMES)} #{pick(LAST_NAMES)}", email: "contact#{i}@example.com",
        role: pick(Contact.roles.keys) }
    end)
  end

  def create_applications
    paths = PATHS.flat_map { |path, weight| [ path ] * weight }
    @histories = Array.new(@application_count) { history(pick(paths)) }
    @applications = insert(Application, @histories.map { application(it) })

    changes = @applications.zip(@histories).flat_map do |id, history|
      history.each_with_index.map { |(status, time), i| { application_id: id, from_status: (history[i - 1].first if i.positive?), to_status: status, changed_at: time } }
    end
    insert(StatusChange, changes, timestamps: false)
    insert(ApplicationContact, @applications.select { chance(15) }.map { { application_id: it, contact_id: pick(@contacts), role: 'hr' } })
  end

  # [[status, time], …], a few days apart and never in the future.
  def history(path)
    time = @now - @random.rand(DAYS * 24).hours
    path.map { [ it, time ].tap { time = [ time + @random.rand(24..240).hours, @now ].min } }
  end

  def application(history)
    skills = SKILLS.sample(4, random: @random)
    title = "#{pick(LEVELS)} #{pick(ROLES)} (#{skills.first})".squish
    salary = @random.rand(60..180) * 1000 if chance(40)
    {
      user_id: @user.id, company_id: pick(@companies), title:, description: description(title, skills), status: history.last.first,
      applied_at: history.to_h['applied']&.to_date, source: pick(Application.sources.keys), location_type: pick(Application.location_types.keys),
      employment_type: pick(Application.employment_types.keys), salary_min: salary, salary_max: salary && (salary * 1.25).round,
      salary_currency: ('USD' if salary), salary_period: ('year' if salary), asked_referral: chance(10), reached_out: chance(20),
      notes: ("Talk about #{skills.last} in the first call." if chance(30)), created_at: history.first.last, last_activity_at: history.last.last
    }
  end

  def description(title, skills)
    duties = Array.new(12) { "- Build, run and improve services with #{pick(skills)} and #{pick(SKILLS)}, together with product and design." }
    "## About the role\n\nWe are looking for a #{title} to join our team.\n\n## What you will do\n\n#{duties.join("\n")}\n\n" \
      "## What you bring\n\n#{skills.map { "- Several years of experience with **#{it}**" }.join("\n")}"
  end

  # Two rounds for everybody who got to the interviews; the next one is coming up for those still in them.
  def create_interviews
    rounds = @applications.zip(@histories).flat_map do |id, history|
      time = history.to_h['interviewing'] or next []
      open = history.last.first == 'interviewing'
      [ { application_id: id, position: 1, name: nil, interview_type: 'technical', outcome: 'passed', scheduled_at: time },
        { application_id: id, position: 2, name: 'Final round', interview_type: 'hiring_manager', outcome: open ? 'pending' : 'passed',
          scheduled_at: open ? @now + @random.rand(24..480).hours : time + 1.day } ]
    end
    ids = insert(InterviewRound, rounds)
    insert(InterviewRoundContact, ids.map { { interview_round_id: it, contact_id: pick(@contacts) } })
  end
end
