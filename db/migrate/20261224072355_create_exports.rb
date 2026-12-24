class CreateExports < ActiveRecord::Migration[8.1]
  def change
    # Files the user asked for; made in the background and deleted after a day.
    create_table :exports do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :format, null: false
      t.jsonb :filters, null: false, default: {}
      t.string :status, null: false, default: 'pending'
      t.integer :row_count
      t.timestamps
    end
    add_index :exports, %i[user_id created_at]
    add_index :exports, :created_at
  end
end
