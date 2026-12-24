class CreateInterviewRoundContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :interview_round_contacts do |t|
      t.references :interview_round, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :contact, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end
    add_index :interview_round_contacts, %i[interview_round_id contact_id], unique: true
  end
end
