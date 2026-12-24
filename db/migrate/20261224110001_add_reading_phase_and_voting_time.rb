# A round now opens with the question alone ("reading"). The host then starts
# 30 seconds for writing, followed by 45 seconds for voting.
class AddReadingPhaseAndVotingTime < ActiveRecord::Migration[7.1]
  def up
    add_column :games, :voting_seconds, :integer, null: false, default: 45
    change_column_default :games, :answer_seconds, 30
    execute "UPDATE games SET answer_seconds = 30"
    change_column_default :rounds, :phase, "reading"
  end

  def down
    change_column_default :rounds, :phase, "writing"
    change_column_default :games, :answer_seconds, 45
    execute "UPDATE games SET answer_seconds = 45"
    remove_column :games, :voting_seconds
  end
end
