class CreateGames < ActiveRecord::Migration[7.1]
  def change
    create_table :games do |t|
      t.string  :code, null: false
      t.string  :status, null: false, default: "lobby"
      t.references :host, null: false, foreign_key: { to_table: :users }
      t.integer :current_round_number, null: false, default: 0
      t.integer :answer_seconds, null: false, default: 45
      t.timestamps
    end
    add_index :games, :code, unique: true
  end
end
