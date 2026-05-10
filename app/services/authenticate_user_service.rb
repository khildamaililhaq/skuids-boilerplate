# frozen_string_literal: true

class AuthenticateUserService < ApplicationService
  option :username
  option :password

  def call
    user = CoreUser.find_by(username: username) || TenantUser.find_by(username: username)
    return nil unless user&.valid_password?(password)
    user
  end
end
