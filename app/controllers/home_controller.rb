class HomeController < ApplicationController
  def index
    if core_user_signed_in?
      redirect_to core_dashboard_path
    elsif tenant_user_signed_in?
      redirect_to tenant_dashboard_path
    else
      redirect_to login_path
    end
  end
end
