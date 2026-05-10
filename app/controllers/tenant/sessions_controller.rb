# frozen_string_literal: true

class Tenant::SessionsController < ApplicationController
  layout "application"

  def new
    @tenant_user = TenantUser.new
  end

  def create
    @tenant_user = TenantUser.find_by(username: params[:tenant_user][:username])
    if @tenant_user&.valid_password?(params[:tenant_user][:password])
      sign_in(:tenant_user, @tenant_user)
      redirect_to root_path, notice: "Berhasil masuk."
    else
      @tenant_user ||= TenantUser.new(username: params[:tenant_user][:username])
      flash.now[:alert] = "Invalid username or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    sign_out(:tenant_user)
    redirect_to tenant_login_path, notice: "Berhasil keluar."
  end
end
