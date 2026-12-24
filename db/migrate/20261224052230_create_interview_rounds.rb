class CreateInterviewRounds < ActiveRecord::Migration[8.1]
  def change
    create_table :interview_rounds do |t|
      t.references :application, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.integer :position, null: false, limit: 2 # round number
      t.string :name
      t.datetime :scheduled_at
      t.string :interview_type
      t.string :outcome, null: false, default: 'pending'
      t.text :notes

      t.timestamps
    end
    add_index :interview_rounds, %i[application_id position]
    add_index :interview_rounds, :scheduled_at # upcoming interviews
  end
end
