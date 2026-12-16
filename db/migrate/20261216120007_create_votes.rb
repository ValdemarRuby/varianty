class CreateVotes < ActiveRecord::Migration[7.1]
  def change
    create_table :votes do |t|
      t.references :round, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true    # voter
      t.references :answer, null: false, foreign_key: true  # chosen option
      t.timestamps
    end
    add_index :votes, [:round_id, :user_id], unique: true
  end
end
