# frozen_string_literal: true

class Tenant::NotificationsController < Tenant::BaseController
  include Crud::Configurable

  before_action :authenticate_tenant_user!
  before_action :set_notification, only: [ :show, :mark_as_read ]

  helper CrudHelper
  helper_method :notification_config

  crud_config model: Notification do |c|
    c.column :message, label: "Message", searchable: true
    c.column :read, label: "Read", boolean: true
    c.column :created_at, label: "Created At", sortable: true, datetime: true
    c.column :notifiable_type, label: "Resource Type"

    c.filter :read_status, label: "Status", type: :select, options: [
      [ "All", "all" ],
      [ "Unread", "unread" ],
      [ "Read", "read" ]
    ]
    c.filter :created_at, label: "Date", type: :date_range
  end

  def index_paths
    {
      base: tenant_notifications_path,
      show: ->(record) { tenant_notification_path(record) },
      new: nil,
      edit: nil,
      delete: nil
    }
  end

  def show_paths(record)
    {
      edit: nil,
      delete: nil,
      back: tenant_notifications_path
    }
  end

  def index_component_args(**overrides)
    super(show_new_button: false, **overrides)
  end

  def notification_config
    resource_config
  end

  def index
    base_scope = policy_scope_for_index

    # Apply read/unread filter
    if params[:q]&.dig(:read_status).present?
      case params[:q][:read_status]
      when "unread"
        base_scope = base_scope.unread
      when "read"
        base_scope = base_scope.read
      end
      # Remove read_status from params to prevent ransack error
      params[:q].delete(:read_status)
    end

    @q = base_scope.ransack(params[:q])
    @notifications = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def show
    authorize @notification
  end

  def mark_as_read
    authorize @notification
    @notification.read!
    redirect_to tenant_notifications_path, notice: "Notification marked as read"
  end

  def mark_all_as_read
    Notification.for_user(current_tenant_user.id).unread.update_all(read_at: Time.current)
    redirect_to tenant_notifications_path, notice: "All notifications marked as read"
  end

  private

  def set_notification
    @notification = Notification.find(params[:id])
  end

  def policy_scope_for_index
    policy_scope(Notification)
  end
end
