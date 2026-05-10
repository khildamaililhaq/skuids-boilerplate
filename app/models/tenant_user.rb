class TenantUser < User
  belongs_to :tenant, required: true

  validates :email, presence: true, uniqueness: true

  ROLES = %w[SuperAdmin Admin Staff Production Cashier].freeze

  def self.ransackable_attributes(auth_object = nil)
    %w[name username email phone_number created_at updated_at tenant_id]
  end

  # Assign roles scoped to tenant
  def assign_tenant_role(role_name, tenant = self.tenant)
    return unless ROLES.include?(role_name)

    # Remove existing tenant roles
    ROLES.each { |r| remove_role(r.to_sym, tenant) }

    # Add new role
    add_role(role_name.to_sym, tenant)
  end

  # Get role for this tenant
  def tenant_role
    roles.find_by(resource_id: tenant.id, resource_type: "Tenant")&.name
  end
end
