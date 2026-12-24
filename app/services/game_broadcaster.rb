# Pushes live updates to all surfaces subscribed to the game's streams.
#  - Screen and host share one game-wide stream ("game_<id>").
#  - Each player gets their own stream ("game_<id>_player_<uid>") because the
#    player surface is personalised (depends on the viewer).
class GameBroadcaster
  class << self
    # The phase changed: redraw every surface.
    def refresh(game)
      game.reload
      round = game.current_round

      update(game, "screen_frame", "screen/stage", game: game, round: round)
      update(game, "host_frame", "host/panel", game: game, round: round)

      players(game).each do |gp|
        Turbo::StreamsChannel.broadcast_update_to(
          "game_#{game.id}_player_#{gp.user_id}",
          target: "play_frame",
          partial: "play/surface",
          locals: { game: game, round: round, me: gp.user }
        )
      end
    end

    # Someone answered or voted. Phones and the host's form are left alone,
    # otherwise text that is still being typed would be wiped.
    def progress(game)
      game.reload
      round = game.current_round

      update(game, "screen_frame", "screen/stage", game: game, round: round)
      return unless round
      # No form to protect while voting, and the last vote unlocks the results button.
      return update(game, "host_frame", "host/panel", game: game, round: round) if round.voting?

      update(game, "host_answers", "host/answers", game: game, round: round, players: players(game))
    end

    # A new player: their avatar falls as a snowflake, then joins the row.
    # The lobby is not redrawn, so the QR code stays exactly as it was.
    def player_joined(game, user)
      append(game, "flakes", "screen/snowflake", user: user)
      append(game, "lobby_players", "screen/player_slot", user: user, arriving: true)
      Turbo::StreamsChannel.broadcast_update_to(game.stream_name, target: "lobby_count", html: players(game).count.to_s)
      update(game, "host_frame", "host/panel", game: game, round: nil)
    end

    # The host corrected a score. Nothing that a player may be typing into is
    # redrawn, and the screen is redrawn only when it shows the scores.
    def score_changed(game, player)
      game.reload
      round = game.current_round
      scores_shown = game.finished? || (game.in_progress? && (round.nil? || round.results?))
      update(game, "screen_frame", "screen/stage", game: game, round: round) if scores_shown

      stream = "game_#{game.id}_player_#{player.user_id}"
      if scores_shown
        Turbo::StreamsChannel.broadcast_update_to(stream, target: "play_frame", partial: "play/surface",
                                                  locals: { game: game, round: round, me: player.user })
      else
        Turbo::StreamsChannel.broadcast_update_to(stream, target: "my_score", html: "#{player.score} б.")
      end
    end

    # The host removed a player: tell their phone and take them off the screen.
    def player_removed(game, user)
      game.reload
      Turbo::StreamsChannel.broadcast_update_to(
        "game_#{game.id}_player_#{user.id}",
        target: "play_frame",
        partial: "play/removed",
        locals: { game: game }
      )
      return progress(game) unless game.lobby?

      Turbo::StreamsChannel.broadcast_remove_to(game.stream_name, target: "flake_#{user.id}")
      Turbo::StreamsChannel.broadcast_remove_to(game.stream_name, target: "lobby_player_#{user.id}")
      Turbo::StreamsChannel.broadcast_update_to(game.stream_name, target: "lobby_count", html: players(game).count.to_s)
    end

    private

    def players(game)
      game.game_players.includes(:user).where.not(user_id: game.host_id)
    end

    def update(game, target, partial, **locals)
      Turbo::StreamsChannel.broadcast_update_to(game.stream_name, target: target, partial: partial, locals: locals)
    end

    def append(game, target, partial, **locals)
      Turbo::StreamsChannel.broadcast_append_to(game.stream_name, target: target, partial: partial, locals: locals)
    end
  end
end
