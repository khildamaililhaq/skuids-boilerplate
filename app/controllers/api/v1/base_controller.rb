# frozen_string_literal: true

class Api::V1::BaseController < ActionController::API
  include SerializeAndPaginate

  before_action :authenticate_user!
  before_action :current_tenant

  respond_to :json

  # Security: Handle common exceptions
  rescue_from ActionController::RoutingError, with: :render_not_found
  rescue_from Devise::MissingWarden, with: :render_unauthorized
  rescue_from JWT::DecodeError, with: :render_unauthorized
  rescue_from JWT::ExpiredSignature, with: :render_token_expired
  rescue_from JWT::VerificationError, with: :render_unauthorized

  # CRITICAL: Disable session storage for stateless API
  before_action :drop_session_cookie

  def current_tenant
    @current_tenant = current_user&.tenant
  end

  private

  # OWASP: Ensure no session cookies are set for API requests
  def drop_session_cookie
    request.session_options[:skip] = true
  end

  def render_unauthorized
    render json: {
      error: "Unauthorized",
      message: "Invalid or missing authentication token"
    }, status: :unauthorized
  end

  def render_token_expired
    render json: {
      error: "Token Expired",
      message: "Your session has expired. Please refresh your token or login again."
    }, status: :unauthorized
  end

  def render_not_found
    render json: { error: "Not Found" }, status: :not_found
  end
end
