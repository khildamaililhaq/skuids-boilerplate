# frozen_string_literal: true

class Api::V1::SessionsController < Api::V1::BaseController
  skip_before_action :authenticate_user!, only: [ :create, :refresh ]
  skip_before_action :current_tenant, only: [ :create, :refresh ]

  def create
    result = ApiAuthService.new(username: params[:username], password: params[:password]).login

    user = result[:user]
    refresh_token = result[:refresh_token]

    sign_in(user, scope: :user, store: false)
    render_login(user, refresh_token)
  rescue ApplicationService::UnauthorizedError, ApplicationService::ForbiddenError => e
    render_unauthorized(e.message)
  end

  def destroy
    service = ApiAuthService.new(user: current_user)
    service.logout
    sign_out(current_user) if current_user
    render json: { message: "Successfully logged out." }
  rescue ApplicationService::UnauthorizedError => e
    render json: { error: e.message }, status: :unauthorized
  end

  def check_token
    render json: {
      message: "Token is valid.",
      user: user_details(current_user)
    }
  end

  def refresh
    if params[:refresh_token].blank?
      return render json: { error: "Refresh token is required." }, status: :bad_request
    end

    result = ApiAuthService.new(refresh_token: params[:refresh_token]).refresh_access_token
    user = result[:user]

    sign_in(user, scope: :user, store: false)
    token = request.env["warden-jwt_auth.token"]

    render json: {
      message: "Token refreshed successfully.",
      token: token,
      user: user_details(user)
    }
  rescue ApplicationService::UnauthorizedError => e
    render json: { error: e.message }, status: :unauthorized
  end

  private

  def render_login(user, refresh_token)
    # Extract JWT access token from response headers
    token = request.env["warden-jwt_auth.token"]
    render json: {
      message: "Login successful.",
      token: token,
      refresh_token: refresh_token,  # Long-lived (30 days) for mobile app
      user: user_details(user)
    }
  end

  def render_unauthorized(message)
    render json: { error: message }, status: :unauthorized
  end

  def user_details(user)
    {
      id: user.id,
      email: user.email,
      name: user.name,
      type: user.type,
      tenant: current_tenant ? { id: current_tenant.id, name: current_tenant.name } : nil
    }
  end
end
