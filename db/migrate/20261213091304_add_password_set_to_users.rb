class AddPasswordSetToUsers < ActiveRecord::Migration[8.1]
  def change
    # false for accounts created through Google: they have a random password they never saw.
    add_column :users, :password_set, :boolean, null: false, default: true
  end
end
