# frozen_string_literal: true

class Shared::NavbarComponent < ViewComponent::Base
  include Rails.application.routes.url_helpers
  include ActionView::Helpers::FormHelper

  def initialize(title: "Dashboard", context: :core, current_user: nil)
    @title = title
    @context = context
    @current_user = current_user
  end

  def unread_notifications_count
    return 0 unless @current_user
    @_unread_count ||= Notification.for_user(@current_user.id).unread.count
  end

  def recent_notifications(limit = 5)
    return [] unless @current_user
    @_recent_notifications ||= Notification.for_user(@current_user.id).recent.limit(limit)
  end

  def notification_path(notification)
    case @context
    when :core
      core_notification_path(notification)
    when :tenant
      tenant_notification_path(notification)
    else
      "#"
    end
  end

  def all_notifications_path
    case @context
    when :core
      core_notifications_path
    when :tenant
      tenant_notifications_path
    else
      "#"
    end
  end
end
