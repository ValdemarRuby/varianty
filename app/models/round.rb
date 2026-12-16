class Round < ApplicationRecord
  PHASES = %w[writing voting results].freeze

  belongs_to :game
  belongs_to :question

  has_many :answers, dependent: :destroy
  has_many :votes, dependent: :destroy

  validates :number, presence: true
  validates :phase, inclusion: { in: PHASES }

  def writing? = phase == "writing"
  def voting?  = phase == "voting"
  def results? = phase == "results"

  # Players (not the host) expected to submit a bluff.
  def expected_players
    game.players.where.not(id: game.host_id)
  end

  def player_answers
    answers.where(kind: "player")
  end

  def submitted_user_ids
    player_answers.pluck(:user_id)
  end

  def everyone_submitted?
    (expected_players.pluck(:id) - submitted_user_ids).empty?
  end

  def seconds_remaining
    return game.answer_seconds unless phase_started_at
    elapsed = Time.current - phase_started_at
    [game.answer_seconds - elapsed, 0].max.to_i
  end

  def ends_at
    return nil unless phase_started_at
    phase_started_at + game.answer_seconds.seconds
  end

  # Options shown for voting, in shuffled (stored) position order.
  def voting_options
    answers.where.not(kind: "player_matched").order(:position)
  end

  def truth_answer
    answers.find_by(kind: "truth")
  end
end
