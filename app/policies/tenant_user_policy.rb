# frozen_string_literal: true

class TenantUserPolicy < ApplicationPolicy
  # Define what users can do with TenantUser resource

  # Index - who can view the list
  def index?
    true
  end

  # Show - who can view a specific tenant user
  def show?
    true
  end

  # Create - who can create new tenant users
  def create?
    true
  end

  # Update - who can edit tenant users
  def update?
    true
  end

  # Destroy - who can delete tenant users
  def destroy?
    true
  end

  # Scope - filter records based on user permissions
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
