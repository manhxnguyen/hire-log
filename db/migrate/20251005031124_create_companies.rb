class CreateCompanies < ActiveRecord::Migration[8.0]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :website
      t.text :notes
      t.integer :rating
      t.string :location
      t.string :company_type

      t.timestamps
    end

    add_index :companies, :name
    add_index :companies, :company_type
  end
end
