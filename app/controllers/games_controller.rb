class GamesController < ApplicationController
  before_action :require_login, only: [:new, :create, :host, :play,
    :start_game, :start_timer, :add_decoy, :to_voting, :start_voting, :reveal, :next_round, :finish, :destroy]
  before_action :set_game, only: [:show, :screen, :host, :play,
    :start_game, :start_timer, :add_decoy, :to_voting, :start_voting, :reveal, :next_round, :finish, :destroy]
  before_action :require_host, only: [:host, :start_game, :start_timer, :add_decoy,
    :to_voting, :start_voting, :reveal, :next_round, :finish, :destroy]

  def new
    @game = Game.new
    load_hosted_games
  end

  # Host creates a game.
  def create
    @game = Game.new(host: current_user, category: params[:category].presence)
    if @game.save
      @game.game_players.create(user: current_user) # host is also a participant row (not a bluffing player)
      session[:host_id] = current_user.id
      redirect_to host_game_path(@game), status: :see_other
    else
      load_hosted_games
      render :new, status: :unprocessable_content
    end
  end

  def show
    redirect_to screen_game_path(@game)
  end

  # The host deletes one of their finished games, with its scores and answers.
  def destroy
    if @game.finished?
      @game.destroy!
      redirect_to root_path, notice: "Гру #{@game.code} видалено.", status: :see_other
    else
      redirect_to root_path, alert: "Видалити можна лише завершену гру.", status: :see_other
    end
  end

  # Public projector screen (no login required, identified by code).
  def screen
    @round = @game.current_round
    @join_url = join_url(@game.code)
    render "screen/screen", layout: "screen"
  end

  # Host control panel.
  def host
    @round = @game.current_round
    render "host/host"
  end

  # Player surface.
  def play
    @round = @game.current_round
    @me = @game.game_players.find_by(user: current_user)
    redirect_to(join_path(@game.code), alert: "Долучіться до гри.") and return unless @me

    render "play/play"
  end

  # --- Host actions (phase control) ---

  # Closes the lobby and shows the list of players, before the first question.
  def start_game
    if @game.lobby? && @game.players.where.not(id: @game.host_id).exists?
      @game.update!(status: "in_progress")
      broadcast_all
    end
    redirect_to host_game_path(@game), status: :see_other
  end

  # Players can answer from this moment on.
  def start_timer
    @game.current_round&.start_writing!
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  # Host adds their own decoy bluff, before or while the players write.
  def add_decoy
    round = @game.current_round
    if (round&.reading? || round&.writing?) && params[:text].present?
      round.answers.create!(user: nil, text: params[:text], kind: "host_decoy")
      GameBroadcaster.progress(@game)
    end
    redirect_to host_game_path(@game), status: :see_other
  end

  def to_voting
    round = @game.current_round
    VotingPreparer.call(round) if round&.writing?
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  # Players can vote from this moment on.
  def start_voting
    @game.current_round&.start_voting!
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  # Next step of the results. Points are counted after the last one, so the
  # phones don't give the ending away.
  def reveal
    @game.current_round&.advance_reveal!(params[:token])
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  # Shows the next question. Ignored while a round is still being played,
  # so a double click can't skip a question.
  def next_round
    round = @game.current_round
    if @game.in_progress? && (round.nil? || round.results?) && Question.available_for(@game).exists?
      RoundBuilder.call(@game)
      broadcast_all
    end
    redirect_to host_game_path(@game), status: :see_other
  end

  def finish
    @game.update!(status: "finished")
    broadcast_all
    redirect_to host_game_path(@game), status: :see_other
  end

  private

  def load_hosted_games
    @hosted_games = Game.where(host_id: host_ids).includes(:game_players).order(created_at: :desc)
  end

  def set_game
    @game = Game.find_by!(code: params[:id].to_s.upcase)
  end

  def require_host
    redirect_to root_path, alert: "Лише ведучий може керувати грою." unless host_of?(@game)
  end

  # Re-render all live surfaces via Turbo Streams.
  def broadcast_all
    GameBroadcaster.refresh(@game)
  end
end
