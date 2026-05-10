class Tenant < ApplicationRecord
  has_one_attached :image
  has_paper_trail
  resourcify

  enum :level, {
    "HJ Own" => :hj,
    "Licensed" => :licensed,
    "Franchise" => :franchise,
    "Distributor" => :distributor,
    "Reseller" => :reseller
  }

  # Tenant hierarchy relationships
  belongs_to :parent_tenant, class_name: "Tenant", optional: true
  has_many :child_tenants, class_name: "Tenant", foreign_key: :parent_tenant_id, dependent: :nullify

  has_many :tenant_users, dependent: :destroy
  has_many :areas, dependent: :destroy
  has_many :users

  # Validations
  validate :parent_tenant_level_valid

  def self.ransackable_attributes(auth_object = nil)
    [ "address", "created_at", "id", "is_active", "name", "owner_email",
     "owner_name", "owner_phone_number", "status", "updated_at", "parent_tenant_id" ]
  end

  def ransackable_associations(auth_object = nil)
    %w[tenant_users areas parent_tenant child_tenants]
  end

  # Hierarchy helpers
  def root_tenant
    parent_tenant&.root_tenant || self
  end

  def is_root?
    parent_tenant.nil?
  end

  def can_have_children?
    [ "HJ Own", "Licensed" ].include?(level)
  end

  def allowed_child_levels
    case level
    when "HJ Own"
      [ "Licensed", "Distributor", "Reseller" ]
    when "Licensed"
      [ "Distributor", "Reseller" ]
    else
      []
    end
  end

  private

  def parent_tenant_level_valid
    return if parent_tenant.blank?

    unless parent_tenant.allowed_child_levels.include?(level)
      errors.add(:parent_tenant, "cannot have a #{level} tenant as child")
    end
  end
end
