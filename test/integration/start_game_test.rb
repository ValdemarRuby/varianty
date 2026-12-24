require "test_helper"

class StartGameTest < ActionDispatch::IntegrationTest
  setup do
    @host = create_user("Ведуча")
    @game = Game.create!(host: @host)
    @game.game_players.create!(user: @host)
    login_as("Ведуча")
  end

  def add_player(name, score: 0)
    @game.game_players.create!(user: create_user(name), score: score)
  end

  test "starting the game replaces the QR code with the list of players" do
    add_player("Олена")
    get screen_game_path(@game)
    assert_select ".qr-wrap"

    post start_game_game_path(@game)
    assert @game.reload.in_progress?
    assert_nil @game.current_round

    get screen_game_path(@game)
    assert_select ".qr-wrap", count: 0
    assert_select ".board .avatar-name", text: "Олена"

    get host_game_path(@game)
    assert_match "Показати перше питання", response.body
  end

  test "the first question comes as a separate step and a double click does not skip it" do
    add_player("Олена")
    post start_game_game_path(@game)
    2.times { post next_round_game_path(@game) }
    assert_equal 1, @game.reload.current_round_number
    assert @game.current_round.reading?
  end

  test "a game without players does not start" do
    post start_game_game_path(@game)
    assert @game.reload.lobby?
  end

  test "players are sorted by points, then by the Ukrainian alphabet" do
    { "Яна" => 0, "Ірина" => 0, "Йосип" => 0, "Євген" => 0, "Богдан" => 3, "Андрій" => 3, "Ґалаґан" => -2 }
      .each { |name, score| add_player(name, score: score) }
    post start_game_game_path(@game)

    get screen_game_path(@game)
    names = css_select(".board .avatar-name").map(&:text)
    assert_equal %w[Андрій Богдан Євген Ірина Йосип Яна Ґалаґан], names
  end

  test "a tie has several winners and a finished game offers no next round" do
    add_player("Олена", score: 5)
    add_player("Андрій", score: 5)
    add_player("Марія", score: 1)
    post start_game_game_path(@game)
    post next_round_game_path(@game)
    @game.reload.current_round.update!(phase: "results")
    post finish_game_path(@game)

    get screen_game_path(@game)
    assert_select ".winner", text: /Переможці:\s*Андрій, Олена/
    get host_game_path(@game)
    assert_no_match "Наступний раунд", response.body
  end

  test "removing a player before the first question works" do
    player = add_player("Олена")
    add_player("Андрій")
    post start_game_game_path(@game)
    delete game_player_path(@game, player)
    assert_redirected_to host_game_path(@game)
    assert_not GamePlayer.exists?(player.id)
  end
end
