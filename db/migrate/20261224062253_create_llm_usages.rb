class CreateLlmUsages < ActiveRecord::Migration[8.1]
  def change
    # One row per request to Claude: the daily limit counts them, Settings shows them.
    create_table :llm_usages do |t|
      t.references :user, null: false, foreign_key: true, index: false
      # Kept when the application is deleted, so deleting does not free up the limit.
      t.references :application, foreign_key: { on_delete: :nullify }
      t.string :model, null: false
      t.integer :input_tokens, null: false, default: 0
      t.integer :output_tokens, null: false, default: 0
      t.boolean :truncated, null: false, default: false # the text was too long to send in full
      t.boolean :success # NULL while the request is running
      t.string :error_code
      t.datetime :created_at, null: false
    end
    add_index :llm_usages, %i[user_id created_at]
  end
end
