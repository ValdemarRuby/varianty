# Transitions a round from writing -> voting.
# Handles truth-matching bonus and builds the shuffled option list:
# player bluffs + host decoy (optional) + the truth.
class VotingPreparer
  BONUS_FOR_TRUTH_MATCH = 1

  def self.call(round)
    new(round).call
  end

  def initialize(round)
    @round = round
    @game = round.game
  end

  def call
    ensure_truth_answer!
    detect_truth_matches!
    assign_positions!
    @round.update!(phase: "voting", phase_started_at: Time.current)
    @round
  end

  private

  # Make sure the correct answer exists as a 'truth' option.
  def ensure_truth_answer!
    return if @round.answers.exists?(kind: "truth")
    @round.answers.create!(
      user: nil,
      text: @round.question.correct_answer,
      kind: "truth"
    )
  end

  # If a player's bluff accidentally equals the truth, give them a bonus
  # and exclude that answer from the voting list (mark player_matched).
  def detect_truth_matches!
    truth_norm = Answer.normalize(@round.question.correct_answer)
    @round.answers.where(kind: "player").find_each do |ans|
      if Answer.normalize(ans.text) == truth_norm
        ans.update!(kind: "player_matched", matched_truth: true)
        award(ans.user_id, BONUS_FOR_TRUTH_MATCH)
      end
    end
  end

  def assign_positions!
    options = @round.answers.votable.to_a.shuffle
    options.each_with_index do |ans, i|
      ans.update_column(:position, i + 1)
    end
  end

  def award(user_id, points)
    gp = @game.game_players.find_by(user_id: user_id)
    gp&.increment!(:score, points)
  end
end
