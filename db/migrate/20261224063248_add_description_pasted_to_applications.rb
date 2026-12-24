class AddDescriptionPastedToApplications < ActiveRecord::Migration[8.1]
  def change
    # The user pasted the job description: read that text instead of the job page.
    add_column :applications, :description_pasted, :boolean, null: false, default: false
  end
end
