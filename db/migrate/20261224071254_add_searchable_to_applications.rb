class AddSearchableToApplications < ActiveRecord::Migration[8.1]
  def up
    # What the search looks in; see Searchable, which keeps it up to date.
    add_column :applications, :searchable, :tsvector
    add_index :applications, :searchable, using: :gin

    execute <<~SQL
      UPDATE applications SET searchable =
        setweight(to_tsvector('english', translate(coalesce(title, ''), '/<>', '   ')), 'A') ||
        setweight(to_tsvector('simple', translate(coalesce(title, ''), '/<>', '   ')), 'A') ||
        setweight(to_tsvector('simple', translate(coalesce((SELECT name FROM companies WHERE companies.id = applications.company_id), ''), '/<>', '   ')), 'A') ||
        setweight(to_tsvector('english', translate(coalesce((SELECT name FROM companies WHERE companies.id = applications.company_id), ''), '/<>', '   ')), 'A') ||
        setweight(to_tsvector('english', translate(coalesce(description, ''), '/<>', '   ')), 'B') ||
        setweight(to_tsvector('english', translate(coalesce(notes, ''), '/<>', '   ')), 'C')
    SQL
  end

  def down
    remove_column :applications, :searchable
  end
end
