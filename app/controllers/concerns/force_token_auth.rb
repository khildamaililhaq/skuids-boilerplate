# frozen_string_literal: true

module ForceTokenAuth
  extend ActiveSupport::Concern

  included do
    before_action :reject_session_auth
  end

  private

  def reject_session_auth
    # Only allow requests with a valid Bearer token for all API requests
    auth = request.headers["Authorization"]
    unless auth&.start_with?("Bearer ")
      render json: { error: "Token required" }, status: :unauthorized
    end
  end
end
