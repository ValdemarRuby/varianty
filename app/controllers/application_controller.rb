class ApplicationController < ActionController::Base
  helper_method :current_user, :logged_in?

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def logged_in?
    current_user.present?
  end

  def require_login
    return if logged_in?
    redirect_to login_path, alert: "Спочатку увійдіть."
  end

  # Host access is kept apart from the player identity, so joining a game
  # as a player in the same browser doesn't lock the host out of the panel.
  def host_of?(game)
    host_ids.include?(game.host_id)
  end

  def host_ids
    [session[:user_id], session[:host_id]].compact.uniq
  end

  def log_in(user)
    session[:user_id] = user.id
    @current_user = user
  end

  def log_out
    session.delete(:user_id)
    session.delete(:host_id)
    @current_user = nil
  end
end
