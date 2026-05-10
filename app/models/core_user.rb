class CoreUser < User
  validates :email, presence: true, uniqueness: true

  ROLES = %w[SuperAdmin Admin Staff].freeze

  def self.ransackable_attributes(auth_object = nil)
    %w[name username email phone_number created_at updated_at]
  end

  # Assign role (global, not resource-scoped)
  def assign_role(role_name)
    return unless ROLES.include?(role_name)

    # Remove existing roles
    ROLES.each { |r| remove_role(r.to_sym) }

    # Add new role
    add_role(role_name.to_sym)
  end

  # Get current role
  def current_role
    roles.where(resource_id: nil, resource_type: nil).first&.name
  end

  # Check if user is super admin
  def super_admin?
    current_role == "SuperAdmin"
  end
end
