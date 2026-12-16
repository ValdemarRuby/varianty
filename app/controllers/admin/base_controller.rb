module Admin
  class BaseController < ApplicationController
    before_action :require_admin

    private

    def admin_password
      ENV["ADMIN_PASSWORD"].presence ||
        Rails.application.credentials.dig(:admin_password).presence ||
        (Rails.env.development? ? "admin" : nil)
    end

    def admin?
      session[:admin] == true
    end
    helper_method :admin?

    def require_admin
      redirect_to admin_login_path, alert: "Потрібен доступ адміністратора." unless admin?
    end
  end
end
