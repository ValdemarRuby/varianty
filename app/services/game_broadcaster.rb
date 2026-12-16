# Pushes live updates to all surfaces subscribed to the game's streams.
#  - Screen and host share one game-wide stream ("game_<id>").
#  - Each player gets their own stream ("game_<id>_player_<uid>") because the
#    player surface is personalised (depends on the viewer).
class GameBroadcaster
  def self.refresh(game)
    game.reload
    round = game.current_round

    # Screen (projector)
    Turbo::StreamsChannel.broadcast_replace_to(
      game.stream_name,
      target: "screen_frame",
      partial: "screen/stage",
      locals: { game: game, round: round }
    )

    # Host panel
    Turbo::StreamsChannel.broadcast_replace_to(
      game.stream_name,
      target: "host_frame",
      partial: "host/panel",
      locals: { game: game, round: round }
    )

    # Players — one personalised broadcast each
    game.game_players.includes(:user).where.not(user_id: game.host_id).each do |gp|
      Turbo::StreamsChannel.broadcast_replace_to(
        "game_#{game.id}_player_#{gp.user_id}",
        target: "play_frame",
        partial: "play/surface",
        locals: { game: game, round: round, me: gp.user }
      )
    end
  end
end
