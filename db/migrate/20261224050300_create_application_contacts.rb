class CreateApplicationContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :application_contacts do |t|
      t.references :application, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :contact, null: false, foreign_key: { on_delete: :cascade }
      t.string :role, null: false # hr / referrer

      t.timestamps
    end
    add_index :application_contacts, %i[application_id contact_id role], unique: true
  end
end
