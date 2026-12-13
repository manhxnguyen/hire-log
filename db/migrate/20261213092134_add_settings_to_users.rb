class AddSettingsToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.string :name
      t.string :locale # nil = follow the browser
      t.string :theme, null: false, default: 'system'
      t.string :time_zone, null: false, default: 'Etc/UTC' # IANA identifier, e.g. Asia/Ho_Chi_Minh
      t.text :anthropic_api_key # Active Record Encryption (ciphertext)
      t.integer :llm_daily_limit, null: false, default: 50
      t.datetime :api_key_validated_at
    end
  end
end
