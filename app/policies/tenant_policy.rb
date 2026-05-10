# frozen_string_literal: true

class TenantPolicy < ApplicationPolicy
  # Define what users can do with Tenant resource

  # Index - who can view the list
  def index?
    # Example: Only users with 'admin' or 'manager' role
    # user.has_role?(:admin) || user.has_role?(:manager)
    true # Allow all for now
  end

  # Show - who can view a specific tenant
  def show?
    # Example: Admin can see all, others can only see their own
    # user.has_role?(:admin) || record.owner_email == user.email
    true
  end

  # Create - who can create new tenants
  def create?
    # Example: Only admins can create
    # user.has_role?(:admin)
    true
  end

  # Update - who can edit tenants
  def update?
    # Example: Admin or the owner
    # user.has_role?(:admin) || record.owner_email == user.email
    true
  end

  # Destroy - who can delete tenants
  def destroy?
    # Example: Only admins
    # user.has_role?(:admin)
    true
  end

  # Scope - filter records based on user permissions
  class Scope < ApplicationPolicy::Scope
    def resolve
      # Example: Admins see all, others see only their own
      # if user.has_role?(:admin)
      #   scope.all
      # else
      #   scope.where(owner_email: user.email)
      # end

      scope.all # Show all for now
    end
  end
end
