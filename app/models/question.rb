class Question < ApplicationRecord
  belongs_to :game, optional: true

  validates :prompt, presence: true
  validates :correct_answer, presence: true

  scope :global, -> { where(game_id: nil) }

  # Pick a global question not yet used in this game's rounds.
  def self.pick_for(game)
    used_ids = game.rounds.pluck(:question_id)
    global.where.not(id: used_ids).order("RANDOM()").first ||
      global.order("RANDOM()").first
  end
end
