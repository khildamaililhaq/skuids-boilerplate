# frozen_string_literal: true

class NotificationPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    user_owns_notification?
  end

  def mark_as_read?
    user_owns_notification?
  end

  def mark_all_as_read?
    true
  end

  private

  def user_owns_notification?
    @record.user_id == @user.id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.for_user(user.id)
    end
  end
end
