# The question's own trap option: choosing it costs 2 points.
# Nullable, because questions created earlier don't have one yet.
class AddWrongAnswerToQuestions < ActiveRecord::Migration[7.1]
  def change
    add_column :questions, :wrong_answer, :text
  end
end
