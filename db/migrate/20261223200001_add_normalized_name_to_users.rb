class AddNormalizedNameToUsers < ActiveRecord::Migration[7.1]
  def up
    add_column :users, :normalized_name, :string

    # Backfill using Ruby downcasing (locale-independent, Unicode-aware).
    User.reset_column_information
    User.find_each do |u|
      u.update_columns(normalized_name: u.name.to_s.strip.downcase)
    end

    change_column_null :users, :normalized_name, false
    add_index :users, :normalized_name, unique: true

    # Remove the old Postgres lower() index (unreliable for Cyrillic).
    remove_index :users, name: "index_users_on_lower_name", if_exists: true
  end

  def down
    add_index :users, "lower(name)", unique: true, name: "index_users_on_lower_name"
    remove_index :users, :normalized_name
    remove_column :users, :normalized_name
  end
end
