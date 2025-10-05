class CreateApplications < ActiveRecord::Migration[8.0]
  def change
    create_table :applications do |t|
      t.references :job, null: false, foreign_key: true, index: true
      t.string :status, null: false, default: 'saved'
      t.string :hr_name
      t.string :hr_linkedin
      t.boolean :asked_referral, default: false
      t.string :referral_name
      t.string :referral_linkedin
      t.text :notes
      t.datetime :applied_at

      t.timestamps
    end

    add_index :applications, :status
    add_index :applications, :applied_at
  end
end
