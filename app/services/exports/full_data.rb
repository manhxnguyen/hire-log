module Exports
  # A ZIP with everything the user has in Hirelog: a JSON file per table, and their
  # applications once more as a spreadsheet. `source` covers all their applications.
  class FullData
    BATCH_SIZE = 200
    # Secrets are of no use outside Hirelog, and the file may end up anywhere.
    SECRETS = %w[password_digest anthropic_api_key].freeze

    # Returns the content of the file. `source`: an Exports::Source.
    def self.call(source) = new(source).call

    # The rows of each table that belong to a user. Exports themselves are left out: they are
    # copies of the rest, and are gone after a day.
    def self.tables(user_id)
      applications = Application.where(user_id:).select(:id)
      rounds = InterviewRound.where(application_id: applications)
      { users: User.where(id: user_id), identities: Identity.where(user_id:), sessions: Session.where(user_id:),
        companies: Company.where(user_id:), contacts: Contact.where(user_id:), applications: Application.where(user_id:),
        application_contacts: ApplicationContact.where(application_id: applications), status_changes: StatusChange.where(application_id: applications),
        interview_rounds: rounds, interview_round_contacts: InterviewRoundContact.where(interview_round_id: rounds.select(:id)),
        llm_usages: LlmUsage.where(user_id:) }
    end

    def initialize(source)
      @source = source
    end

    def call
      buffer = Zip::OutputStream.write_buffer do |zip|
        self.class.tables(@source.user.id).each do |table, rows|
          zip.put_next_entry("#{table}.json")
          write_json(zip, rows)
        end
        zip.put_next_entry('applications.csv')
        zip.write(Csv.call(@source))
      end
      buffer.string
    end

    private

    # A JSON array with a row per line, written a few rows at a time.
    def write_json(zip, rows)
      separator = "[\n"
      rows.find_each(batch_size: BATCH_SIZE) do |row|
        zip.write("#{separator}#{JSON.generate(row.as_json(except: SECRETS))}")
        separator = ",\n"
      end
      zip.write(separator == "[\n" ? "[]\n" : "\n]\n")
    end
  end
end
