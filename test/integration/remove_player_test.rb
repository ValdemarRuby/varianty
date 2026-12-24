require "test_helper"
require "turbo/broadcastable/test_helper"

class RemovePlayerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup do
    @host, @first, @second = %w[Ведуча Перший Другий].map { |name| create_user(name) }
    @game = Game.create!(host: @host)
    @host_row, @row, @other_row = [@host, @first, @second].map { |u| @game.game_players.create!(user: u) }
  end

  test "host sees a remove button and can remove a player from the lobby" do
    login_as("Ведуча")
    get host_game_path(@game)
    assert_select "form[action=?]", game_player_path(@game, @row)

    screen = nil
    phone = capture_turbo_stream_broadcasts("game_#{@game.id}_player_#{@first.id}") do
      screen = capture_turbo_stream_broadcasts(@game.stream_name) do
        delete game_player_path(@game, @row)
      end
    end

    assert_redirected_to host_game_path(@game)
    assert_not GamePlayer.exists?(@row.id)
    assert_equal ["flake_#{@first.id}", "lobby_player_#{@first.id}", "lobby_count"], screen.map { |s| s["target"] }
    assert_match join_path(@game.code), phone.first.to_html
  end

  test "removed player can join again" do
    login_as("Ведуча")
    delete game_player_path(@game, @row)
    assert @game.reload.join!(@first)
  end

  test "only the host can remove players, and the host cannot be removed" do
    login_as("Перший")
    delete game_player_path(@game, @other_row)
    assert_redirected_to root_path

    reset!
    login_as("Ведуча")
    delete game_player_path(@game, @host_row)
    assert_equal 3, @game.game_players.count
  end

  test "removing the last player who had not answered closes writing" do
    round = RoundBuilder.call(@game)
    round.start_writing!
    round.answers.create!(user: @first, text: "вигадка", kind: "player")
    login_as("Ведуча")
    delete game_player_path(@game, @other_row)
    assert round.reload.collected?
  end
end
