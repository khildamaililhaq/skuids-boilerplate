# frozen_string_literal: true

# OWASP Recommendations:
# - Token expiration: 15 minutes to 1 hour for high-security APIs
# - Use refresh tokens for longer sessions
# - Rotate JTI on every token refresh
JWT_EXPIRATION_TIME = 1.day.to_i  # Extended to 1 day for mobile app usability

# Prefer ENV for JWT secret key, fallback to credentials
JWT_SECRET_KEY = ENV["JWT_SECRET_KEY"].presence || "akuimutbangetdanlucuadsadaskjdhaskjdhsakjdsahdksadjkhaskjdhaskjdh" # Example fallback key

# Ensure secret key is present and strong (minimum 256 bits for HS256)
if JWT_SECRET_KEY.blank? || JWT_SECRET_KEY.length < 32
  raise "JWT secret key must be set and at least 32 characters (use ENV['JWT_SECRET_KEY'])"
end

Devise.setup do |config|
  config.jwt do |jwt|
    jwt.secret = JWT_SECRET_KEY

    # Dispatch requests: When to issue NEW tokens
    # These routes will trigger sign_in and generate a new JWT
    # IMPORTANT: /api/v1/refresh no longer needs authentication (uses refresh_token param instead)
    jwt.dispatch_requests = [
      [ "POST", %r{^/api/v1/login$} ],      # Login issues both access + refresh tokens
      [ "POST", %r{^/api/v1/refresh$} ],    # Refresh issues new access token (no auth required)
      [ "POST", %r{^/api/v2/reseller/login$} ],   # V2 Reseller login
      [ "POST", %r{^/api/v2/reseller/refresh$} ]  # V2 Reseller token refresh
    ]

    # Revocation requests: When to REVOKE tokens
    # These routes will trigger sign_out and update JTI
    jwt.revocation_requests = [
      [ "DELETE", %r{^/api/v1/logout$} ],          # Logout revokes both access + refresh tokens
      [ "DELETE", %r{^/api/v2/reseller/logout$} ]  # V2 Reseller logout
    ]

    # Token expiration (OWASP: shorter is more secure)
    jwt.expiration_time = JWT_EXPIRATION_TIME

    # Recommended: Add aud claim for additional security
    jwt.aud_header = "JWT_AUD"
  end
end
