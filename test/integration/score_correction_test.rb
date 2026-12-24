require "test_helper"
require "turbo/broadcastable/test_helper"

class ScoreCorrectionTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup do
    @host, @first, @second = %w[Ведуча Перший Другий].map { |name| create_user(name) }
    @game = Game.create!(host: @host, status: "in_progress")
    @host_row, @row, @other = [@host, @first, @second].map { |u| @game.game_players.create!(user: u, score: 2) }
    login_as("Ведуча")
  end

  def correct(player, change, amount)
    patch game_player_path(@game, player), params: { change: change, amount: amount }
  end

  test "host adds and subtracts points, for one player only" do
    correct(@row, "add", 3)
    assert_redirected_to host_game_path(@game)
    assert_equal 5, @row.reload.score
    correct(@row, "subtract", 7)
    assert_equal(-2, @row.reload.score)
    assert_equal 2, @other.reload.score
  end

  test "the buttons ask for confirmation" do
    get host_game_path(@game)
    assert_select "#points_#{@row.id} button[data-turbo-confirm]", count: 2
  end

  test "nonsense amounts are ignored" do
    [["add", 0], ["add", -5], ["add", 1000], ["add", "багато"], ["multiply", 2]].each { |change, amount| correct(@row, change, amount) }
    assert_equal 2, @row.reload.score
  end

  test "only the host can change scores, and not their own row" do
    correct(@host_row, "add", 5)
    assert_equal 2, @host_row.reload.score

    reset!
    login_as("Перший")
    correct(@row, "add", 5)
    assert_redirected_to root_path
    assert_equal 2, @row.reload.score
  end

  test "while players are writing, only the score on that phone changes" do
    RoundBuilder.call(@game).start_writing!
    phone = nil
    screen = capture_turbo_stream_broadcasts(@game.stream_name) do
      phone = capture_turbo_stream_broadcasts("game_#{@game.id}_player_#{@first.id}") { correct(@row, "add", 1) }
    end
    assert_empty screen
    assert_equal ["my_score"], phone.map { |s| s["target"] }
    assert_match "3 б.", phone.first.to_html
  end

  test "the table on the screen is updated after a round and after the game" do
    RoundBuilder.call(@game).update!(phase: "results")
    [nil, "finished"].each do |status|
      @game.update!(status: status) if status
      screen = capture_turbo_stream_broadcasts(@game.stream_name) { correct(@row, "add", 1) }
      assert_equal ["screen_frame"], screen.map { |s| s["target"] }
    end
    get screen_game_path(@game)
    assert_select ".winner", text: /Перший/
  end
end
