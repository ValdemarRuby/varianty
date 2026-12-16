# Computes scoring for a round at reveal time, per "Варіанти" rules:
#  +2  to each player who voted for the TRUTH
#  +1  to a bluff's author for EACH vote their bluff received
#  -1  to each player who voted for the HOST's decoy (host_decoy)
#  (truth-match bonus is handled earlier in VotingPreparer)
#
# Returns an array of per-answer result hashes for display.
class ScoreCalculator
  TRUTH_POINTS       = 2
  BLUFF_VOTE_POINTS  = 1
  HOST_DECOY_PENALTY = -1

  def self.call(round)
    new(round).call
  end

  def initialize(round)
    @round = round
    @game = round.game
  end

  def call
    ActiveRecord::Base.transaction do
      score_truth_guessers!
      score_bluff_authors!
      penalize_host_decoy_believers!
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

  # -1 to each voter who fell for the host's decoy
  def penalize_host_decoy_believers!
    decoy_ids = @round.answers.where(kind: "host_decoy").pluck(:id)
    return if decoy_ids.empty?
    votes.select { |v| decoy_ids.include?(v.answer_id) }.each do |v|
      award(v.user_id, HOST_DECOY_PENALTY)
    end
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
