# The host corrects a player's score or removes a player, e.g. so they can
# rejoin with another name or selfie.
class PlayersController < ApplicationController
  MAX_CORRECTION = 100

  before_action :require_login, :set_game, :require_host, :set_player

  def update
    amount = params[:amount].to_i
    if @player && amount.between?(1, MAX_CORRECTION) && params[:change].in?(%w[add subtract])
      @player.increment!(:score, params[:change] == "add" ? amount : -amount)
      GameBroadcaster.score_changed(@game, @player)
    end
    redirect_to host_game_path(@game), status: :see_other
  end

  def destroy
    remove(@game, @player) if @player
    redirect_to host_game_path(@game), status: :see_other
  end

  private

  def set_game
    @game = Game.find_by!(code: params[:game_id].to_s.upcase)
  end

  def require_host
    return if host_of?(@game)

    redirect_to root_path, alert: "Лише ведучий може керувати грою.", status: :see_other
  end

  # The host's own row is never touched.
  def set_player
    @player = @game.game_players.where.not(user_id: @game.host_id).find_by(id: params[:id])
  end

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
