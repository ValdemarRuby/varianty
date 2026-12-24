require "test_helper"

class RoundTimersTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @host, @first, @second = %w[Ведуча Перший Другий].map { |name| create_user(name) }
    @game = Game.create!(host: @host)
    [@host, @first, @second].each { |u| @game.game_players.create!(user: u) }
    @round = RoundBuilder.call(@game)
  end

  def submit(text)
    post submit_answer_game_round_path(@game, @round), params: { text: text }
  end

  test "the question is shown first and nobody can answer until the host starts the timer" do
    login_as("Перший")
    get play_game_path(@game)
    assert_match @round.question.prompt, response.body
    assert_select "textarea", count: 0
    submit("зарано")
    assert_equal 0, @round.answers.count

    reset!
    login_as("Ведуча")
    get host_game_path(@game)
    assert_select "form[action=?]", start_timer_game_path(@game)
    post start_timer_game_path(@game)
    assert @round.reload.writing?

    reset!
    login_as("Перший")
    get play_game_path(@game)
    assert_select "textarea"
    submit("вчасно")
    assert_equal 1, @round.answers.count
  end

  test "30 seconds for writing, 45 for voting" do
    @round.start_writing!
    assert_equal 30, @round.duration
    VotingPreparer.call(@round)
    @round.start_voting!
    assert_equal 45, @round.duration
  end

  test "writing closes by itself when the time is up" do
    @round.start_writing!
    @round.answers.create!(user: @first, text: "вигадка", kind: "player")
    job = enqueued_jobs.find { |j| j["job_class"] == "RoundTimerJob" }
    assert_in_delta @round.ends_at.to_f + 2, job[:at], 1

    RoundTimerJob.perform_now(@round, "writing")
    assert @round.reload.collected?
  end

  test "all options are shown for discussion until the host starts voting" do
    @round.start_writing!
    @round.answers.create!(user: @second, text: "вигадка", kind: "player")
    login_as("Перший")
    submit("остання відповідь")
    assert @round.reload.collected?

    get screen_game_path(@game)
    assert_match "Усі відповіли", response.body
    assert_select ".option", count: @round.voting_options.count
    assert_select ".option .txt", text: "остання відповідь"
    assert_select ".option .tag", count: 0 # nothing gives the truth away
    get play_game_path(@game)
    assert_select ".opt-row", count: @round.voting_options.count
    assert_select ".opt-btn", count: 0
    post vote_game_round_path(@game, @round, answer_id: @round.truth_answer.id)
    assert_equal 0, @round.votes.count

    # Waiting for the host is not limited in time.
    travel 10.minutes do
      reset!
      login_as("Ведуча")
      post start_voting_game_path(@game)
      assert @round.reload.voting_open?
      get screen_game_path(@game)
      assert_select ".option .txt", text: "остання відповідь"

      reset!
      login_as("Перший")
      get play_game_path(@game)
      assert_select ".opt-btn"
    end
  end

  test "a late timer does not touch a round that has moved on" do
    @round.start_writing!
    VotingPreparer.call(@round)
    @round.start_voting!
    ScoreCalculator.call(@round)
    RoundTimerJob.perform_now(@round, "writing")
    RoundTimerJob.perform_now(@round, "voting")
    assert @round.reload.results?
  end

  test "votes are not accepted after 45 seconds" do
    @round.start_writing!
    VotingPreparer.call(@round)
    @round.start_voting!
    login_as("Перший")

    travel 50.seconds do
      get play_game_path(@game)
      assert_match "Час на голосування вийшов", response.body
      post vote_game_round_path(@game, @round, answer_id: @round.truth_answer.id)
    end
    assert_equal 0, @round.votes.count

    post vote_game_round_path(@game, @round, answer_id: @round.truth_answer.id)
    assert_equal 1, @round.votes.count
  end

  test "revealing twice counts points once" do
    @round.start_writing!
    VotingPreparer.call(@round)
    @round.start_voting!
    @round.votes.create!(user: @first, answer: @round.truth_answer)
    2.times { ScoreCalculator.call(@round) }
    assert_equal 2, @game.game_players.find_by!(user: @first).score
  end
end
