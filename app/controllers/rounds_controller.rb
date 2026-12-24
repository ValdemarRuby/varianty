class RoundsController < ApplicationController
  before_action :require_login
  before_action :set_game_and_round

  # Player submits a bluff during writing phase.
  def submit_answer
    return redirect_back_to_play("Зараз не час писати варіант.") unless @round.writing?
    return redirect_back_to_play("Ведучий не пише варіанти.") if current_user.id == @game.host_id

    existing = @round.answers.find_by(user: current_user, kind: %w[player player_matched])
    return redirect_back_to_play("Ви вже відправили варіант.") if existing

    ms = elapsed_ms
    @round.answers.create!(
      user: current_user,
      text: params[:text].to_s.strip,
      kind: "player",
      submitted_ms: ms
    )

    # Auto-advance if everyone has answered
    if @round.reload.everyone_submitted?
      VotingPreparer.call(@round)
      GameBroadcaster.refresh(@game)
    else
      GameBroadcaster.progress(@game)
    end

    redirect_to play_game_path(@game), status: :see_other
  end

  # Player votes for an option during voting phase.
  def vote
    return redirect_back_to_play("Зараз не час голосувати.") unless @round.voting?
    return redirect_back_to_play("Час на голосування вийшов.") unless @round.voting_open?
    answer = @round.answers.find(params[:answer_id])

    vote = @round.votes.find_or_initialize_by(user: current_user)
    vote.answer = answer
    if vote.save
      GameBroadcaster.progress(@game)
      redirect_to play_game_path(@game), notice: "Голос зараховано.", status: :see_other
    else
      redirect_to play_game_path(@game), alert: vote.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def set_game_and_round
    @game = Game.find_by!(code: params[:game_id].to_s.upcase)
    @round = @game.rounds.find(params[:id])
  end

  def elapsed_ms
    return nil unless @round.phase_started_at
    ((Time.current - @round.phase_started_at) * 1000).to_i
  end

  def redirect_back_to_play(msg)
    redirect_to play_game_path(@game), alert: msg, status: :see_other
  end
end
