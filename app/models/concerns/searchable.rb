# Full-text search over an application's title, company, description and notes, in PostgreSQL.
# Search::PgBackend is the only user of the scope; everything else goes through Search::Applications.
#
# The `searchable` column holds the words, most important first (A: title and company,
# B: description, C: notes). It is written by the database in the same transaction as the text.
module Searchable
  extend ActiveSupport::Concern

  TEXT_COLUMNS = %w[title company_id description notes].freeze
  # PostgreSQL reads "React/Node" as one word and skips what looks like an HTML tag
  # ("List<String>"), so these characters count as spaces.
  # Title and company are also stored unstemmed: "managem" then finds "management".
  SEPARATORS = '/<>'
  REINDEX_SQL = <<~SQL.freeze
    searchable =
      setweight(to_tsvector('english', translate(coalesce(title, ''), '/<>', '   ')), 'A') ||
      setweight(to_tsvector('simple', translate(coalesce(title, ''), '/<>', '   ')), 'A') ||
      setweight(to_tsvector('simple', translate(coalesce((SELECT name FROM companies WHERE companies.id = applications.company_id), ''), '/<>', '   ')), 'A') ||
      setweight(to_tsvector('english', translate(coalesce((SELECT name FROM companies WHERE companies.id = applications.company_id), ''), '/<>', '   ')), 'A') ||
      setweight(to_tsvector('english', translate(coalesce(description, ''), '/<>', '   ')), 'B') ||
      setweight(to_tsvector('english', translate(coalesce(notes, ''), '/<>', '   ')), 'C')
  SQL
  # Around the words found, in the text that comes back; no real text contains these characters.
  MARK_START = "\u{E000}"
  MARK_STOP = "\u{E001}"

  included do
    include PgSearch::Model

    self.ignored_columns += %w[searchable] # large, and only read by the database

    # `against` is where the highlighted excerpt comes from; the search itself uses the column.
    pg_search_scope :full_text, against: %i[description notes], using: {
      tsearch: { dictionary: 'english', prefix: true, tsvector_column: 'searchable',
                 highlight: { StartSel: MARK_START, StopSel: MARK_STOP, MaxFragments: 1, MaxWords: 24, MinWords: 12 } }
    }

    after_save -> { self.class.where(id:).reindex }, if: -> { saved_changes.keys.intersect?(TEXT_COLUMNS) }
  end

  class_methods do
    # Rewrites `searchable` for the applications of the current scope.
    def reindex = update_all(REINDEX_SQL)
  end
end
