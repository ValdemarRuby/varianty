class CreateQuestions < ActiveRecord::Migration[7.1]
  def change
    create_table :questions do |t|
      t.text :prompt, null: false
      t.text :correct_answer, null: false
      t.string :category, default: "general"
      t.references :game, null: true, foreign_key: true  # null => global seed question
      t.timestamps
    end
  end
end
