require "test_helper"

# End-to-end scoring for one round, per "Варіанти" rules:
#  +2 truth guess, +1 per vote on your bluff, -1 for believing host decoy,
#  +1 bonus if your bluff accidentally matches the truth.
class ScoringTest < ActiveSupport::TestCase
  setup do
    @host = User.create!(name: "Host", password: "secret")
    @a = User.create!(name: "A", password: "secret")
    @b = User.create!(name: "B", password: "secret")
    @c = User.create!(name: "C", password: "secret")

    @game = Game.create!(host: @host)
    [@host, @a, @b, @c].each { |u| @game.game_players.create!(user: u) }

    @question = Question.create!(prompt: "Q?", correct_answer: "ПРАВДА", wrong_answer: "ПАСТКА", category: "general")
    @round = @game.rounds.create!(question: @question, number: 1, phase: "writing",
                                  phase_started_at: Time.current)
    @game.update!(current_round_number: 1, status: "in_progress")
  end

  def gp(user) = @game.game_players.find_by(user: user)

  test "truth guess gives +2, bluff votes give +1 each, host decoy belief gives -1" do
    # Players write bluffs
    ans_a = @round.answers.create!(user: @a, text: "брехня А", kind: "player")
    ans_b = @round.answers.create!(user: @b, text: "брехня Б", kind: "player")
    ans_c = @round.answers.create!(user: @c, text: "брехня В", kind: "player")
    # Host adds a decoy
    @round.answers.create!(user: nil, text: "підступ ведучого", kind: "host_decoy")

    VotingPreparer.call(@round)
    @round.start_voting!
    @round.reload
    truth = @round.truth_answer
    decoy = @round.answers.find_by(kind: "host_decoy")

    # Votes: A -> truth (+2 to A). B -> A's bluff (+1 to A). C -> host decoy (-1 to C).
    @round.votes.create!(user: @a, answer: truth)
    @round.votes.create!(user: @b, answer: ans_a)
    @round.votes.create!(user: @c, answer: decoy)

    ScoreCalculator.call(@round)

    assert_equal 3, gp(@a).score, "A: +2 за правду +1 за голос B на її брехню"
    assert_equal 0, gp(@b).score, "B: нічого не вгадав, за його брехню не голосували"
    assert_equal(-1, gp(@c).score, "C: повірив у брехню ведучого")
  end

  test "the truth is recognised whatever apostrophe the phone puts in" do
    @question.update!(correct_answer: "П'ять кав'ярень")
    { @a => "п’ять кав’ярень", @b => "Пʼять  кав`ярень.", @c => "«пять кавярень»" }.each do |user, text|
      @round.answers.create!(user: user, text: text, kind: "player")
    end
    VotingPreparer.call(@round)
    assert_equal ["player_matched"], @round.answers.where(user: [@a, @b, @c]).pluck(:kind).uniq
    assert_equal [1, 1, 1], [@a, @b, @c].map { |user| gp(user).score }
  end

  test "small differences in writing don't matter, but a different answer stays different" do
    same = ->(one, two) { Answer.normalize(one) == Answer.normalize(two) }
    assert same.("Будь-хто", "будь – хто!")
    assert same.("Їжак …", "їжак")
    assert_not same.("-5", "5")
    assert_not same.("3,5", "35")
    assert_not same.("Три", "Тридцять")
  end

  test "bluff matching the truth gives a bonus and is removed from voting options" do
    # A's bluff accidentally equals the correct answer
    @round.answers.create!(user: @a, text: "правда", kind: "player") # normalizes to match "ПРАВДА"
    @round.answers.create!(user: @b, text: "інше", kind: "player")

    VotingPreparer.call(@round)
    @round.start_voting!
    @round.reload

    a_answer = @round.answers.find_by(user: @a)
    assert_equal "player_matched", a_answer.kind
    assert a_answer.matched_truth
    assert_equal 1, gp(@a).score, "A отримує бонус за збіг з правдою"
    # matched answer is excluded from voting options
    assert_not_includes @round.voting_options.map(&:id), a_answer.id
  end

  test "round transitions writing -> voting -> results" do
    @round.answers.create!(user: @a, text: "x", kind: "player")
    assert @round.writing?
    VotingPreparer.call(@round)
    @round.start_voting!
    assert @round.reload.voting?
    ScoreCalculator.call(@round)
    assert @round.reload.results?
  end

  test "player cannot vote for their own answer" do
    a1 = @round.answers.create!(user: @a, text: "моє", kind: "player")
    @round.answers.create!(user: @b, text: "інше", kind: "player")
    VotingPreparer.call(@round)
    @round.start_voting!
    vote = @round.votes.build(user: @a, answer: a1)
    assert_not vote.valid?
  end

  test "the question's wrong answer is one of the options and costs 1 point" do
    VotingPreparer.call(@round)
    @round.start_voting!
    trap = @round.voting_options.find(&:trap?)
    assert_equal "ПАСТКА", trap.text

    @round.votes.create!(user: @a, answer: trap)
    ScoreCalculator.call(@round)
    assert_equal(-1, gp(@a).score)
    assert_equal 0, gp(@b).score
  end

  test "a bluff equal to the wrong answer replaces it instead of appearing twice" do
    bluff = @round.answers.create!(user: @a, text: "пастка", kind: "player")
    VotingPreparer.call(@round)
    @round.start_voting!
    assert_nil @round.voting_options.find(&:trap?)

    @round.votes.create!(user: @b, answer: bluff)
    ScoreCalculator.call(@round)
    assert_equal [1, 0], [gp(@a).score, gp(@b).score]
  end

  test "older questions without a wrong answer still work" do
    @question.update_column(:wrong_answer, nil)
    VotingPreparer.call(@round)
    @round.start_voting!
    assert_equal ["truth"], @round.voting_options.map(&:kind)
  end
end
