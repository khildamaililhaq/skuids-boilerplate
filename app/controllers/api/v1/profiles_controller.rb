# frozen_string_literal: true

class Api::V1::ProfilesController < Api::V1::BaseController
  before_action :authenticate_user!

  # GET /api/v1/profile
  def show
    render json: current_user, serializer: Api::V1::ProfilesSerializer, status: :ok
  end

  # PATCH /api/v1/profile
  def update
    if current_user.update(profile_params.except(:image))
      # Handle image upload separately
      if profile_params[:image].present?
        current_user.image.attach(profile_params[:image])
      end
      render json: current_user, serializer: Api::V1::ProfilesSerializer, status: :ok
    else
      render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/v1/profile/update_password
  def update_password
    unless current_user.valid_password?(password_params[:current_password])
      return render json: { errors: [ "Current password is incorrect" ] }, status: :unprocessable_entity
    end

    if current_user.update(
      password: password_params[:new_password],
      password_confirmation: password_params[:new_password_confirmation]
    )
      # Revoke refresh token to force re-login with new password
      current_user.revoke_refresh_token!
      render json: { message: "Password updated successfully. Please login again." }, status: :ok
    else
      render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/profile
  def destroy
    unless current_user.valid_password?(delete_params[:password])
      return render json: { errors: [ "Password is incorrect" ] }, status: :unprocessable_entity
    end

    if current_user.destroy
      render json: { message: "Account deleted successfully" }, status: :ok
    else
      render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def profile_params
    params.permit(:name, :email, :phone_number, :address, :image)
  end

  def password_params
    params.permit(:current_password, :new_password, :new_password_confirmation)
  end

  def delete_params
    params.permit(:password)
  end
end
