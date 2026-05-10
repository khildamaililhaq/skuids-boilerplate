# frozen_string_literal: true

class ApiAuthService < ApplicationService
  option :username, optional: true
  option :password, optional: true
  option :refresh_token, optional: true
  option :user, optional: true

  API_USER_TYPES = %w[SalesMaintain SalesDelivery SalesAcquisition SalesGeneral].freeze

  def login
    auth_user = User.find_by(username: username)
    unauthorized!("Invalid username or password.") unless auth_user&.valid_password?(password)
    forbidden!("Your user role is not permitted to log in here.") unless api_user?(auth_user)

    ensure_jti(auth_user)
    issued_refresh_token = auth_user.generate_refresh_token!
    { user: auth_user, refresh_token: issued_refresh_token }
  end

  def refresh_access_token
    unauthorized!("Refresh token is required.") if refresh_token.blank?

    auth_user = User.find_by(refresh_token: refresh_token)
    unauthorized!("Invalid or expired refresh token. Please login again.") unless auth_user&.valid_refresh_token?(refresh_token)

    ensure_jti(auth_user)
    { user: auth_user }
  end

  def logout
    unauthorized!("No active session found.") unless user
    user.revoke_refresh_token!
    user
  end

  private

  def ensure_jti(auth_user)
    auth_user.update_column(:jti, SecureRandom.uuid) if auth_user.jti.blank?
  end

  def api_user?(auth_user)
    API_USER_TYPES.include?(auth_user.type)
  end

  def unauthorized!(message)
    raise ApplicationService::UnauthorizedError, message
  end

  def forbidden!(message)
    raise ApplicationService::ForbiddenError, message
  end
end
