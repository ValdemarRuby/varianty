class GamesController < ApplicationController
  before_action :require_login, only: [:new, :create, :host, :play,
    :start_round, :add_decoy, :to_voting, :reveal, :next_round, :finish]
  before_action :set_game, only: [:show, :screen, :host, :play,
    :start_round, :add_decoy, :to_voting, :reveal, :next_round, :finish]
  before_action :require_host, only: [:host, :start_round, :add_decoy,
    :to_voting, :reveal, :next_round, :finish]

  def new
    @game = Game.new
  end

  # Host creates a game.
  def create
    @game = Game.new(host: current_user)
    if @game.save
      @game.game_players.create(user: current_user) # host is also a participant row (not a bluffing player)
      redirect_to host_game_path(@game), status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    redirect_to screen_game_path(@game)
  end

  # Public projector screen (no login required, identified by code).
  def screen
    @round = @game.current_round
    @join_url = join_url(@game.code)
    render layout: "screen"
  end

  # Host control panel.
  def host
    @round = @game.current_round
  end

  # Player surface.
  def play
    @round = @game.current_round
    @me = @game.game_players.find_by(user: current_user)
    redirect_to(join_path(@game.code), alert: "Долучіться до гри.") and return unless @me
  end

  # --- Host actions (phase control) ---

  def start_round
    RoundBuilder.call(@game)
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  # Host adds their own decoy bluff during the writing phase.
  def add_decoy
    round = @game.current_round
    if round&.writing? && params[:text].present?
      round.answers.create!(user: nil, text: params[:text], kind: "host_decoy")
    end
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  def to_voting
    round = @game.current_round
    VotingPreparer.call(round) if round&.writing?
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  def reveal
    round = @game.current_round
    @results = ScoreCalculator.call(round) if round&.voting?
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  def next_round
    RoundBuilder.call(@game)
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  def finish
    @game.update!(status: "finished")
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  private

  def set_game
    @game = Game.find_by!(code: params[:id].to_s.upcase)
  end

  def require_host
    redirect_to root_path, alert: "Лише ведучий може керувати грою." unless @game.host_id == current_user&.id
  end

  # Re-render all live surfaces via Turbo Streams.
  def broadcast_all
    GameBroadcaster.refresh(@game)
  end
end
