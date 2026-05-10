# frozen_string_literal: true


class Core::SettingsController < Core::BaseController
  include TabManageable


  def profile
    @user = current_core_user
    @tab = build_tab("core_settings_tab", active: "details")
    render :profile
  end

  def password
    @user = current_core_user
    @tab = build_tab("core_settings_tab", active: "security")
    render :password
  end

  def log
    @user = current_core_user
    @versions = @user.versions.order(created_at: :desc).limit(50)
    @tab = build_tab("core_settings_tab", active: "logs")
    render :log
  end

  def update_profile
    @user = current_core_user
    if @user.update(profile_params)
      redirect_to profile_core_settings_path, notice: "Profil berhasil diperbarui."
    else
      @tab = build_tab("core_settings_tab", active: "details")
      render :profile, status: :unprocessable_entity
    end
  end

  def update_password
    @user = current_core_user
    if @user.update_with_password(password_params)
      bypass_sign_in(@user)
      redirect_to password_core_settings_path, notice: "Kata sandi berhasil diperbarui."
    else
      @tab = build_tab("core_settings_tab", active: "security")
      render :password, status: :unprocessable_entity
    end
  end

  private

  def profile_params
    params.require(:core_user).permit(:name, :username, :email, :phone_number, :address)
  rescue ActionController::ParameterMissing
    params.require(:user).permit(:name, :username, :email, :phone_number, :address)
  end

  def password_params
    params.require(:core_user).permit(:current_password, :password, :password_confirmation)
  rescue ActionController::ParameterMissing
    params.require(:user).permit(:current_password, :password, :password_confirmation)
  end
end
