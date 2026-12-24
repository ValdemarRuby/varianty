# Computes scoring at the end of the reveal, per "Варіанти" rules:
#  +2  to each player who voted for the TRUTH
#  +1  to a bluff's author for EACH vote their bluff received
#  -1  to each player who voted for a wrong answer: the host's decoy (host_decoy)
#      or the question's own one (trap)
#  (truth-match bonus is handled earlier in VotingPreparer)
#
# Returns an array of per-answer result hashes for display.
class ScoreCalculator
  TRUTH_POINTS       = 2
  BLUFF_VOTE_POINTS  = 1
  WRONG_PENALTY      = -1

  def self.call(round)
    new(round).call
  end

  def initialize(round)
    @round = round
    @game = round.game
  end

  def call
    @round.with_lock do
      next unless @round.voting? || @round.revealing? # a double click must not count points twice

      score_truth_guessers!
      score_bluff_authors!
      penalize_wrong_answers!
      @round.update!(phase: "results")
    end
    results_breakdown
  end

  private

  def votes
    @votes ||= @round.votes.includes(:answer, :user).to_a
  end

  # +2 for each voter who picked the truth
  def score_truth_guessers!
    truth = @round.truth_answer
    return unless truth
    votes.select { |v| v.answer_id == truth.id }.each do |v|
      award(v.user_id, TRUTH_POINTS)
    end
  end

  # +1 to bluff author per vote received (player bluffs only)
  def score_bluff_authors!
    @round.answers.where(kind: "player").each do |ans|
      count = votes.count { |v| v.answer_id == ans.id }
      award(ans.user_id, count * BLUFF_VOTE_POINTS) if count > 0
    end
  end

  def penalize_wrong_answers!
    votes.select { |v| v.answer.host_decoy? || v.answer.trap? }.each { |v| award(v.user_id, WRONG_PENALTY) }
  end

  def award(user_id, points)
    return if points.zero?
    gp = @game.game_players.find_by(user_id: user_id)
    gp&.increment!(:score, points)
  end

  # Per-option summary for the reveal screen.
  def results_breakdown
    @round.answers.order(:position).map do |ans|
      voters = votes.select { |v| v.answer_id == ans.id }.map { |v| v.user.name }
      {
        answer: ans,
        kind: ans.kind,
        text: ans.text,
        author: ans.user&.name,
        votes: voters,
        vote_count: voters.size
      }
    end
  end
end
