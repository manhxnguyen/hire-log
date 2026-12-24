# A user with at least one row in every table that holds user data, for the full export and the
# deletion of an account.
module AccountHelpers
  FRAMEWORK_TABLES = %w[schema_migrations ar_internal_metadata active_storage_variant_records].freeze

  def create_full_account(**attributes)
    create(:user, :with_api_key, **attributes).tap do |user|
      user.sessions.create!(ip_address: '127.0.0.1', user_agent: 'Browser')
      create(:identity, user:)
      company = create(:company, user:, name: 'Ánh Dương')
      contact = create(:contact, user:, company:)
      application = create(:application, user:, company:, title: 'Kỹ sư Ruby', description: 'We use Rails')
      create(:application_contact, application:, contact:)
      create(:interview_round_contact, interview_round: create(:interview_round, application:), contact:)
      create(:llm_usage, user:, application:)
      create(:export, :done, user:)
    end
  end

  # Rows per table with user data.
  def row_counts
    connection = ActiveRecord::Base.connection
    (connection.tables - FRAMEWORK_TABLES).sort.index_with { connection.select_value("SELECT COUNT(*) FROM #{connection.quote_table_name(it)}") }
  end
end

RSpec.configure { it.include AccountHelpers }
