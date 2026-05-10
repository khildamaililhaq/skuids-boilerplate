# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    create?
  end

  def update?
    false
  end

  def edit?
    update?
  end

  def destroy?
    false
  end

  protected

  # ========================================
  # Authentication Helpers
  # ========================================

  # Check if user is a CoreUser (HQ admin)
  def core_user?
    user.is_a?(CoreUser)
  end

  # Check if user is a TenantUser (branch staff)
  def tenant_user?
    user.is_a?(TenantUser)
  end

  # Get the current tenant if user is a TenantUser
  def current_tenant
    tenant_user? ? user.tenant : nil
  end

  # Check if user is a Sales user (any type)
  def sales_user?
    user.is_a?(SalesAcquisition) || user.is_a?(SalesMaintain) || user.is_a?(SalesDelivery)
  end

  # Check if user is a SalesAcquisition user
  def sales_acquisition_user?
    user.is_a?(SalesAcquisition)
  end

  # Check if user is a SalesMaintain user
  def sales_maintain_user?
    user.is_a?(SalesMaintain)
  end

  # Check if user is a SalesDelivery user
  def sales_delivery_user?
    user.is_a?(SalesDelivery)
  end

  # Get sales user type (if applicable)
  # Returns: :acquisition, :maintain, :delivery, or nil
  def sales_user_type
    return :acquisition if sales_acquisition_user?
    return :maintain if sales_maintain_user?
    return :delivery if sales_delivery_user?
    nil
  end

  # Get the current tenant for sales users
  def sales_current_tenant
    sales_user? ? user.tenant : nil
  end

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NoMethodError, "You must define #resolve in #{self.class}"
    end

    private

    attr_reader :user, :scope
  end
end
