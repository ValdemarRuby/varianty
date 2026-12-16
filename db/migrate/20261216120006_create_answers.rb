class CreateAnswers < ActiveRecord::Migration[7.1]
  def change
    create_table :answers do |t|
      t.references :round, null: false, foreign_key: true
      t.references :user, null: true, foreign_key: true   # null => the truth option
      t.text    :text, null: false
      t.string  :kind, null: false, default: "player"     # player / truth / host_decoy
      t.integer :position                                  # shuffled display order
      t.integer :submitted_ms                              # ms from phase start
      t.boolean :matched_truth, null: false, default: false
      t.timestamps
    end
  end
end
