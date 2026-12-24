class CreateCompanies < ActiveRecord::Migration[8.1]
  def change
    create_table :companies do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.string :normalized_name, null: false # downcased, suffixes ("Inc", "LLC") dropped: used for matching
      t.string :website, limit: 2048
      t.string :domain # host of the website without "www.": used for matching
      t.string :location
      t.string :company_type # direct / staffing_agency
      t.integer :rating, limit: 2 # 1–5
      t.text :notes # Markdown

      t.timestamps
    end
    add_index :companies, %i[user_id normalized_name], unique: true
    add_index :companies, %i[user_id domain]
    add_check_constraint :companies, 'rating BETWEEN 1 AND 5', name: 'companies_rating_range'
  end
end
