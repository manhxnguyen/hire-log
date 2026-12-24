class CreateContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      # Deleting a company keeps its contacts, just unlinked.
      t.references :company, foreign_key: { on_delete: :nullify }
      t.string :name, null: false
      t.string :linkedin_url, limit: 2048
      t.string :email
      t.string :role, null: false, default: 'other' # hr / recruiter / referrer / interviewer / other
      t.text :notes # Markdown

      t.timestamps
    end
    add_index :contacts, %i[user_id name]
  end
end
