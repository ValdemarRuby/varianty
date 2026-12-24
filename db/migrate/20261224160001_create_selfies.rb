# Players' photos live in the database, because Heroku deletes files from the
# disk on every restart. A separate table keeps them out of ordinary user queries.
class CreateSelfies < ActiveRecord::Migration[7.1]
  def change
    create_table :selfies do |t|
      t.references :user, null: false, index: { unique: true }, foreign_key: { on_delete: :cascade }
      t.string :content_type, null: false
      t.binary :data, null: false
      t.timestamps
    end
  end
end
