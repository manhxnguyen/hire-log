class CreateInterviewRounds < ActiveRecord::Migration[8.0]
  def change
    create_table :interview_rounds do |t|
      t.references :application, null: false, foreign_key: true, index: true
      t.string :round_name, null: false
      t.datetime :interview_date
      t.string :interviewers
      t.string :interview_type
      t.text :notes
      t.text :feedback

      t.timestamps
    end

    add_index :interview_rounds, :interview_date
    add_index :interview_rounds, :interview_type
  end
end
