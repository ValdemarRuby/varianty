module Admin
  class GamesController < BaseController
    def index
      @games = Game.includes(:host, rounds: :question, game_players: :user).order(created_at: :desc)
    end

    # Removes the game with its players, rounds, answers and votes.
    # Accounts, selfies and the question bank stay.
    def destroy
      game = Game.find_by!(code: params[:id].to_s.upcase)
      game.destroy!
      redirect_to admin_games_path, notice: "Гру #{game.code} видалено.", status: :see_other
    end
  end
end
