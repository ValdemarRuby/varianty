# The host removes a player, e.g. so they can rejoin with another name or selfie.
class PlayersController < ApplicationController
  before_action :require_login

  def destroy
    game = Game.find_by!(code: params[:game_id].to_s.upcase)
    unless host_of?(game)
      return redirect_to root_path, alert: "Лише ведучий може керувати грою.", status: :see_other
    end

    player = game.game_players.where.not(user_id: game.host_id).find_by(id: params[:id])
    remove(game, player) if player
    redirect_to host_game_path(game), status: :see_other
  end

  private

  def remove(game, player)
    player.destroy!
    GameBroadcaster.player_removed(game, player.user)

    # They may have been the only one we were still waiting for.
    round = game.current_round
    return unless round&.writing? && round.submitted_user_ids.any? && round.everyone_submitted?

    VotingPreparer.call(round)
    GameBroadcaster.refresh(game)
  end
end
