# frozen_string_literal: true

class SessionsController < ApplicationController
  layout "application"

  def new
    @user = User.new
  end

  def create
    user = AuthenticateUserService.new(username: params[:user][:username], password: params[:user][:password]).call
    if user
      if user.is_a?(CoreUser)
        sign_in(:core_user, user)
        redirect_to core_dashboard_path, notice: "Berhasil masuk sebagai pengguna Core."
      elsif user.is_a?(TenantUser)
        sign_in(:tenant_user, user)
        redirect_to tenant_dashboard_path, notice: "Berhasil masuk sebagai pengguna Tenant."
      else
        flash.now[:alert] = "Unknown user type."
        @user = User.new(username: params[:user][:username])
        render :new, status: :unprocessable_entity
      end
    else
      flash.now[:alert] = "Invalid username or password."
      @user = User.new(username: params[:user][:username])
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    sign_out(:core_user)
    sign_out(:tenant_user)
    redirect_to login_path, notice: "Berhasil keluar."
  end
end
