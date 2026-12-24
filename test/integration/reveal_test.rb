require "test_helper"

class RevealTest < ActionDispatch::IntegrationTest
  setup do
    @host, @a, @b, @c, @d = %w[Ведуча Андрій Богдан Віра Галина].map { |name| create_user(name) }
    @game = Game.create!(host: @host)
    [@host, @a, @b, @c, @d].each { |u| @game.game_players.create!(user: u) }
    @round = RoundBuilder.call(@game)
    @round.start_writing!
    @bluff = @round.answers.create!(user: @a, text: "вигадка Андрія", kind: "player")
    @round.answers.create!(user: @b, text: "вигадка Богдана", kind: "player") # nobody believes it
    VotingPreparer.call(@round)
    @round.start_voting!
    login_as("Ведуча")
  end

  def option(kind) = @round.voting_options.find_by!(kind: kind)
  def vote(user, answer) = @round.votes.create!(user: user, answer: answer)
  def score(user) = @game.game_players.find_by!(user: user).score

  def everyone_votes
    vote(@a, option("trap"))
    vote(@b, @bluff)
    vote(@c, @bluff)
    vote(@d, option("truth"))
  end

  def reveal(token = @round.reload.reveal_token)
    post reveal_game_path(@game), params: { token: token }
    @round.reload
  end

  test "results wait until everyone voted or the time is up" do
    vote(@a, option("truth"))
    assert reveal.voting?
    travel(50.seconds) { assert reveal.revealing? }
  end

  test "during voting the screen shows who has voted and who has not, but not for what" do
    vote(@a, option("truth"))
    get screen_game_path(@game)
    assert_equal ["Андрій"], css_select(".avatar.answered .avatar-name").map(&:text)
    assert_equal %w[Богдан Віра Галина], css_select(".waiting .avatar-name").map(&:text)
    assert_select ".votes", count: 0

    travel 50.seconds do
      get screen_game_path(@game)
      assert_select ".waiting", count: 0
    end
  end

  test "wrong answer first, then believed bluffs, then the truth, then points" do
    everyone_votes

    reveal
    get screen_game_path(@game)
    assert_select ".reveal.wrong .reveal-text", text: /#{Regexp.escape(@round.question.wrong_answer)}/
    assert_select ".voters .avatar-name", text: "Андрій"
    assert_select ".voters .points.minus", text: "−1"

    reveal
    get screen_game_path(@game)
    assert_select ".reveal.bluff .avatar-name", text: "Андрій"
    assert_select ".reveal.bluff .points", text: "+2"
    assert_equal %w[Богдан Віра], css_select(".voters .avatar-name").map(&:text)

    reveal
    get screen_game_path(@game)
    assert_select ".reveal.truth"
    assert_select ".voters .avatar-name", text: "Галина"
    assert_equal [0, 0, 0, 0], [@a, @b, @c, @d].map { |u| score(u) }

    assert reveal.results?
    assert_equal [1, 0, 0, 2], [@a, @b, @c, @d].map { |u| score(u) }
  end

  test "a double click does not skip a step" do
    everyone_votes
    token = @round.reload.reveal_token
    2.times { reveal(token) }
    assert_equal ["revealing", 0], [@round.phase, @round.reveal_step]
  end

  test "phones do not give the results away" do
    everyone_votes
    2.times { reveal }
    reset!
    login_as("Галина")
    get play_game_path(@game)
    assert_match "Дивіться на великий екран", response.body
    assert_no_match @round.question.correct_answer, response.body
  end

  test "steps with no votes still work" do
    travel 50.seconds do
      reveal
      get screen_game_path(@game)
      assert_match "Ніхто не попався", response.body
      reveal
      get screen_game_path(@game)
      assert_match "Ніхто не вгадав", response.body
      get host_game_path(@game)
      assert_response :success
      assert reveal.results?
    end
  end
end
