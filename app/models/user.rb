class User < ApplicationRecord
  has_one_attached :image
  rolify

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: self

  # CRITICAL: JTIMatcher strategy for token revocation
  # This updates jti column on sign_out, invalidating all existing tokens
  include Devise::JWT::RevocationStrategies::JTIMatcher

  # Ensure NO session storage for API (stateless authentication)
  self.skip_session_storage = [ :http_auth, :params_auth ]

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :username, presence: true, uniqueness: true
  validates :name, presence: true
  validates :phone_number, presence: true, uniqueness: true

  # IMPORTANT: Only generate JTI for API users (sales types)
  # TenantUser and CoreUser use session-based auth and don't need JTI
  before_create :generate_jti, if: :api_user?
  before_validation :clear_blank_password

  has_paper_trail

  # Associations
  belongs_to :tenant, optional: true
  belongs_to :area, optional: true
  has_many :notifications, dependent: :destroy

  # Mobile App: Refresh Token Configuration
  REFRESH_TOKEN_EXPIRATION = 30.days

  # Generate a new refresh token for mobile app
  def generate_refresh_token!
    return unless api_user?

    self.refresh_token = SecureRandom.urlsafe_base64(32)
    self.refresh_token_expires_at = REFRESH_TOKEN_EXPIRATION.from_now
    save!
    refresh_token
  end

  # Validate refresh token
  def valid_refresh_token?(token)
    return false unless api_user?
    return false if refresh_token.blank?
    return false if refresh_token_expires_at.blank?
    return false if refresh_token_expires_at < Time.current

    ActiveSupport::SecurityUtils.secure_compare(refresh_token, token)
  end

  # Revoke refresh token
  def revoke_refresh_token!
    return unless api_user?

    update_columns(
      refresh_token: nil,
      refresh_token_expires_at: nil
    )
  end

  private

  def generate_jti
    self.jti ||= SecureRandom.uuid
  end

  # Clear password and password_confirmation if they are blank
  # This allows updates without changing the password
  def clear_blank_password
    if password.blank?
      self.password = nil
      self.password_confirmation = nil
    end
  end

  # Check if this is an API user type (needs JWT)
  def api_user?
    %w[SalesMaintain SalesDelivery SalesAcquisition SalesGeneral].include?(type)
  end
end
