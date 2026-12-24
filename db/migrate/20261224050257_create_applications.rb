class CreateApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :applications do |t|
      t.references :user, null: false, foreign_key: true, index: false
      # Deleting a company keeps its applications, just unlinked.
      t.references :company, foreign_key: { on_delete: :nullify }
      t.string :title # NULL only while a pasted URL is being read (M3)
      t.string :source_url, limit: 2048
      t.string :normalized_url, limit: 2048 # source_url without tracking params, for duplicates (filled in M3)
      t.string :linkedin_url, limit: 2048
      t.string :official_url, limit: 2048
      t.text :description # Markdown
      t.string :status, null: false, default: 'wishlist'
      t.string :location_type
      t.string :employment_type
      t.string :source
      t.date :applied_at
      t.decimal :salary_min, precision: 12, scale: 2
      t.decimal :salary_max, precision: 12, scale: 2
      t.string :salary_currency, limit: 3 # ISO 4217, e.g. USD
      t.string :salary_period
      t.boolean :asked_referral, null: false, default: false
      t.boolean :reached_out, null: false, default: false
      t.text :notes # Markdown
      t.string :extraction_status # NULL = entered by hand
      t.string :extraction_error
      t.jsonb :user_edited_fields, null: false, default: [] # never overwritten by the extractor (spec A6)
      t.datetime :last_activity_at, null: false

      t.timestamps
    end
    add_index :applications, %i[user_id status]
    add_index :applications, %i[user_id applied_at]
    add_index :applications, %i[user_id last_activity_at]
    add_index :applications, %i[user_id normalized_url], unique: true, where: 'normalized_url IS NOT NULL'
  end
end
