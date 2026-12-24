class Round < ApplicationRecord
  PHASES = %w[reading writing collected voting revealing results].freeze

  belongs_to :game
  belongs_to :question

  has_many :answers, dependent: :destroy
  has_many :votes, dependent: :destroy

  validates :number, presence: true
  validates :phase, inclusion: { in: PHASES }

  # Extra time after the countdown for answers still on their way.
  GRACE = 2.seconds

  def reading? = phase == "reading" # the question is shown, nobody can answer yet
  def writing? = phase == "writing"
  def collected? = phase == "collected" # answers are in, options stay hidden until voting starts
  def voting?  = phase == "voting"
  def revealing? = phase == "revealing" # results shown one answer at a time
  def results? = phase == "results"

  # Players (not the host) expected to submit a bluff.
  def expected_players
    game.players.where.not(id: game.host_id)
  end

  def player_answers
    answers.where(kind: %w[player player_matched])
  end

  def submitted_user_ids
    player_answers.pluck(:user_id)
  end

  def everyone_submitted?
    (expected_players.pluck(:id) - submitted_user_ids).empty?
  end

  # Opens the answer form on the phones and starts the countdown.
  def start_writing!
    with_lock do
      next unless reading?

      update!(phase: "writing", phase_started_at: Time.current)
      schedule_timer
    end
  end

  # Shows the options, opens voting on the phones and starts its countdown.
  def start_voting!
    with_lock do
      next unless collected?

      update!(phase: "voting", phase_started_at: Time.current)
      schedule_timer
    end
  end

  def schedule_timer
    RoundTimerJob.set(wait_until: ends_at + GRACE).perform_later(self, phase)
  end

  # Length of the current phase, or nil if it isn't timed.
  def duration
    { "writing" => game.answer_seconds, "voting" => game.voting_seconds }[phase]
  end

  def ends_at
    phase_started_at + duration.seconds if phase_started_at && duration
  end

  def seconds_remaining
    ends_at ? [ends_at - Time.current, 0].max.ceil : duration
  end

  def voting_open?
    voting? && (ends_at.nil? || Time.current < ends_at + GRACE)
  end

  def everyone_voted?
    (expected_players.pluck(:id) - votes.pluck(:user_id)).empty?
  end

  # The host may reveal the results once everyone voted or the time is up.
  def voting_finished?
    voting? && (!voting_open? || everyone_voted?)
  end

  # Order of the reveal: wrong answers, then bluffs somebody believed
  # (fewest votes first), and the truth at the very end.
  def reveal_steps
    counts = votes.group(:answer_id).count
    options = voting_options.to_a
    chosen = options.select { |a| counts.key?(a.id) }

    options.select(&:trap?) +
      chosen.select(&:host_decoy?) +
      chosen.select(&:player?).sort_by { |a| [counts[a.id], a.position] } +
      options.select(&:truth?)
  end

  def reveal_answer
    reveal_steps[reveal_step]
  end

  # Identifies what the host is looking at, so a double click can't skip a step.
  def reveal_token
    "#{phase}-#{reveal_step}"
  end

  # Voting -> first step -> next step ... -> points and the final table.
  def advance_reveal!(token)
    with_lock do
      next unless token == reveal_token

      if voting_finished?
        update!(phase: "revealing", reveal_step: 0)
      elsif revealing? && reveal_step < reveal_steps.size - 1
        increment!(:reveal_step)
      elsif revealing?
        ScoreCalculator.call(self)
      end
    end
  end

  # Options shown for voting, in shuffled (stored) position order.
  def voting_options
    answers.where.not(kind: "player_matched").order(:position)
  end

  def truth_answer
    answers.find_by(kind: "truth")
  end
end
