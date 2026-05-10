# frozen_string_literal: true

class Core::SessionsController < ApplicationController
  layout "application"

  def new
    @core_user = CoreUser.new
  end

  def create
    @core_user = CoreUser.find_by(username: params[:core_user][:username])
    if @core_user&.valid_password?(params[:core_user][:password])
      sign_in(:core_user, @core_user)
      redirect_to root_path, notice: "Berhasil masuk."
    else
      @core_user ||= CoreUser.new(username: params[:core_user][:username])
      flash.now[:alert] = "Invalid username or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    sign_out(:core_user)
    redirect_to core_login_path, notice: "Berhasil keluar."
  end
end
