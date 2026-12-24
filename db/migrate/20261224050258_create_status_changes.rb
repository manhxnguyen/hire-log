class CreateStatusChanges < ActiveRecord::Migration[8.1]
  def change
    # Immutable history of an application's status; analytics read it later.
    create_table :status_changes do |t|
      t.references :application, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :from_status # NULL for the first entry
      t.string :to_status, null: false
      t.datetime :changed_at, null: false
    end
    add_index :status_changes, %i[application_id changed_at]
    add_index :status_changes, :to_status
  end
end
