require "test_helper"
require "turbo/broadcastable/test_helper"

class RoundUpdatesTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  test "an answer updates the screen but does not redraw other players' phones" do
    host, first, second = %w[Ведуча Перший Другий].map { |name| create_user(name) }
    game = Game.create!(host: host)
    [host, first, second].each { |u| game.game_players.create!(user: u) }
    round = RoundBuilder.call(game)
    round.start_writing!
    second_phone = "game_#{game.id}_player_#{second.id}"

    login_as("Перший")
    screen = nil
    phone = capture_turbo_stream_broadcasts(second_phone) do
      screen = capture_turbo_stream_broadcasts(game.stream_name) do
        post submit_answer_game_round_path(game, round), params: { text: "вигадка" }
      end
    end
    assert_equal %w[screen_frame host_answers], screen.map { |s| s["target"] }
    assert_empty phone

    # Both players are on the screen: one done, one still being waited for.
    get screen_game_path(game)
    assert_equal ["Перший"], css_select(".avatar.answered .avatar-name").map(&:text)
    assert_equal ["Другий"], css_select(".waiting .avatar-name").map(&:text)

    # The last answer closes writing, so now the phones do change.
    login_as("Другий")
    phone = capture_turbo_stream_broadcasts(second_phone) do
      post submit_answer_game_round_path(game, round), params: { text: "інша вигадка" }
    end
    assert_equal ["play_frame"], phone.map { |s| s["target"] }
    assert round.reload.collected?
  end
end
