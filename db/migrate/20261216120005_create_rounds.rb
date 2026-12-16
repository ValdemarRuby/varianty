class CreateRounds < ActiveRecord::Migration[7.1]
  def change
    create_table :rounds do |t|
      t.references :game, null: false, foreign_key: true
      t.references :question, null: false, foreign_key: true
      t.integer :number, null: false
      t.string  :phase, null: false, default: "writing" # writing/voting/results
      t.datetime :phase_started_at
      t.timestamps
    end
    add_index :rounds, [:game_id, :number], unique: true
  end
end
