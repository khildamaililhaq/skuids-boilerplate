# frozen_string_literal: true

module ApiHelpers
  # Helper to get JWT token for authenticated requests in API specs
  def auth_headers(user)
    # Generate JWT token manually for testing
    token = generate_jwt_token(user)
    { 'Authorization' => "Bearer #{token}" }
  end

  # Generate JWT token for a user (mimics what Devise JWT does)
  def generate_jwt_token(user)
    # Ensure user has JTI
    user.update_column(:jti, SecureRandom.uuid) if user.jti.blank?

    payload = {
      jti: user.jti,
      sub: user.id.to_s,
      scp: 'user',
      aud: nil,
      iat: Time.current.to_i,
      exp: (Time.current + 1.hour).to_i
    }

    secret_key = ENV.fetch('JWT_SECRET_KEY') { 'akuimutbangetdanlucuadsadaskjdhaskjdhsakjdsahdksadjkhaskjdhaskjdh' }
    JWT.encode(payload, secret_key, 'HS256')
  end

  # Login helper that returns token directly
  def login_for_api(user)
    post '/api/v1/login', params: {
      username: user.username,
      password: user.password || 'password123'
    }

    if response.status == 200
      JSON.parse(response.body)['token']
    else
      # Fallback to manual token generation
      generate_jwt_token(user)
    end
  end
end

RSpec.configure do |config|
  config.include ApiHelpers, type: :request
end
