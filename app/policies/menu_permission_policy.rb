class MenuPermissionPolicy < ApplicationPolicy
  def index?
    core_user? && user.super_admin?
  end

  def update?
    core_user? && user.super_admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.is_a?(CoreUser) && user.super_admin?
        scope.all
      else
        scope.none
      end
    end
  end
end
