# Results are revealed one answer at a time, at the host's pace.
class AddRevealStepToRounds < ActiveRecord::Migration[7.1]
  def change
    add_column :rounds, :reveal_step, :integer, null: false, default: 0
  end
end
