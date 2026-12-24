module Admin
  class SessionsController < BaseController
    skip_before_action :require_admin, only: [:new, :create]

    def new
      redirect_to admin_questions_path and return if session[:admin]
    end

    def create
      if admin_password.present? && ActiveSupport::SecurityUtils.secure_compare(params[:password].to_s, admin_password)
        session[:admin] = true
        redirect_to admin_questions_path, notice: "Вітаємо в адмінці!", status: :see_other
      else
        flash.now[:alert] = "Невірний пароль адміністратора."
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      session.delete(:admin)
      redirect_to root_path, notice: "Ви вийшли з адмінки.", status: :see_other
    end
  end
end
