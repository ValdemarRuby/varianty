class SessionsController < ApplicationController
  # Generic login (name + password), used outside the QR flow.
  def new
  end

  def create
    user = authenticate_or_register(params[:name], params[:password])
    if user
      log_in(user)
      session[:host_id] = user.id
      redirect_to after_login_path, notice: "Вітаємо, #{user.name}!", status: :see_other
    else
      flash.now[:alert] = "Невірне імʼя або пароль."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    log_out
    redirect_to root_path, notice: "Ви вийшли.", status: :see_other
  end

  # GET /join/:code — landing from the QR code on the projector screen.
  def join
    @game = Game.find_by!(code: params[:code].to_s.upcase)
    session[:join_code] = @game.code

    # Someone who closed the tab goes straight back to their game. The host is
    # left out, so they can still join as a player in the same browser.
    returning = logged_in? && current_user.id != @game.host_id && @game.players.exists?(current_user.id)
    redirect_to play_game_path(@game) if returning && params[:switch].blank?
  end

  # POST /join/:code — create/login user with a selfie, then join the game.
  def join_create
    @game = Game.find_by!(code: params[:code].to_s.upcase)

    if params[:selfie].present? && !Selfie::TYPES.include?(params[:selfie].content_type)
      flash.now[:alert] = "Цей формат фото не підтримується. Виберіть JPG або PNG."
      return render :join, status: :unprocessable_content
    end

    if params[:selfie].present? && params[:selfie].size > Selfie::MAX_SIZE
      flash.now[:alert] = "Фото завелике. Виберіть файл до 10 МБ."
      return render :join, status: :unprocessable_content
    end

    # Once the game has started only its players can come back, so no new accounts.
    user = @game.lobby? ? authenticate_or_register(params[:name], params[:password]) : authenticate(params[:name], params[:password])
    unless user
      flash.now[:alert] = if @game.lobby?
        "Таке імʼя вже зайняте з іншим паролем. Спробуйте інше імʼя або правильний пароль."
      else
        "Невірне імʼя або пароль. Введіть ті самі, з якими починали гру."
      end
      return render :join, status: :unprocessable_content
    end

    user.save_selfie(params[:selfie]) if params[:selfie].present?

    unless user.selfie || !@game.lobby?
      flash.now[:alert] = "Додайте селфі, щоб приєднатися."
      return render :join, status: :unprocessable_content
    end

    log_in(user)

    gp = @game.join!(user)
    if gp
      GameBroadcaster.player_joined(@game, user) if gp.previously_new_record?
      redirect_to play_game_path(@game), status: :see_other
    else
      redirect_to join_path(@game.code), alert: "Долучитися не вдалося: гру вже почато або вже немає місць (максимум #{Game::MAX_PLAYERS}).", status: :see_other
    end
  end

  private

  def authenticate(name, password)
    User.find_by_name(name)&.authenticate(password.to_s) || nil
  end

  # If the name is new -> register. If it exists -> must match password.
  def authenticate_or_register(name, password)
    return nil if name.blank? || password.blank?
    existing = User.find_by_name(name)
    if existing
      existing.authenticate(password) || nil
    else
      user = User.create(name: name, password: password)
      user.persisted? ? user : nil
    end
  end

  def after_login_path
    if session[:join_code].present? && (g = Game.find_by(code: session[:join_code]))
      join_path(g.code)
    else
      root_path
    end
  end
end
