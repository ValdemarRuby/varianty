# Closes writing and prepares the options (writing -> collected).
# They are shown together with the voting timer, when the host says so, see Round#start_voting!.
# Handles truth-matching bonus and builds the shuffled option list:
# player bluffs + host decoy (optional) + the question's wrong answer + the truth.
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
    # Locked, because the timer, the last answer and the host can all get here at once.
    @round.with_lock do
      next unless @round.writing?

      ensure_truth_answer!
      detect_truth_matches!
      add_trap!
      assign_positions!
      @round.update!(phase: "collected", phase_started_at: nil)
    end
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

  # The question's own wrong answer. Left out if somebody already wrote the
  # same thing, so the list never shows two identical options.
  def add_trap!
    trap = @round.question.wrong_answer
    return if trap.blank?

    taken = @round.answers.votable.pluck(:text).map { |text| Answer.normalize(text) }
    return if taken.include?(Answer.normalize(trap))

    @round.answers.create!(user: nil, text: trap, kind: "trap")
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
