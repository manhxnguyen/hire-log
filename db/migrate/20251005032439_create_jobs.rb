class CreateJobs < ActiveRecord::Migration[8.0]
  def change
    create_table :jobs do |t|
      t.references :company, null: false, foreign_key: true, index: true
      t.string :job_id
      t.string :job_title, null: false
      t.text :job_description
      t.string :jd_linkedin_link
      t.string :jd_official_link
      t.string :location_type
      t.string :employment_type
      t.decimal :salary_min, precision: 12, scale: 2
      t.decimal :salary_max, precision: 12, scale: 2
      t.string :salary_currency, default: 'USD'
      t.text :notes

      t.timestamps
    end

    add_index :jobs, :job_id
    add_index :jobs, :job_title
    add_index :jobs, :location_type
    add_index :jobs, :employment_type
    add_index :jobs, [:company_id, :job_id], unique: true, where: "job_id IS NOT NULL"
  end
end
