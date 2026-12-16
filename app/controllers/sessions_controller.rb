class SessionsController < ApplicationController
  # Generic login (name + password), used outside the QR flow.
  def new
  end

  def create
    user = authenticate_or_register(params[:name], params[:password])
    if user
      log_in(user)
      redirect_to after_login_path, notice: "Вітаємо, #{user.name}!", status: :see_other
    else
      flash.now[:alert] = "Невірне імʼя або пароль."
      render :new, status: :unprocessable_entity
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
  end

  # POST /join/:code — create/login user with a selfie, then join the game.
  def join_create
    @game = Game.find_by!(code: params[:code].to_s.upcase)

    user = authenticate_or_register(params[:name], params[:password])
    unless user
      flash.now[:alert] = "Таке імʼя вже зайняте з іншим паролем. Спробуйте інше імʼя або правильний пароль."
      return render :join, status: :unprocessable_entity
    end

    attach_selfie(user)

    unless user.selfie.attached?
      flash.now[:alert] = "Додайте селфі, щоб приєднатися."
      log_out
      return render :join, status: :unprocessable_entity
    end

    log_in(user)

    gp = @game.join!(user)
    if gp
      redirect_to play_game_path(@game), status: :see_other
    else
      redirect_to join_path(@game.code), alert: "Долучитися не вдалося: гру вже почато або досягнуто 12 гравців.", status: :see_other
    end
  end

  private

  # If the name is new -> register. If it exists -> must match password.
  def authenticate_or_register(name, password)
    return nil if name.blank? || password.blank?
    existing = User.find_by_name(name)
    if existing
      existing.authenticate(password) || nil
    else
      User.create(name: name, password: password)
    end
  end

  def attach_selfie(user)
    file = params[:selfie]
    return if file.blank?
    user.selfie.attach(file)
  end

  def after_login_path
    if session[:join_code].present? && (g = Game.find_by(code: session[:join_code]))
      join_path(g.code)
    else
      root_path
    end
  end
end
