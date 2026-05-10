module Api
  module V1
    class NotificationsController < BaseController
      before_action :set_notification, only: [ :show, :mark_as_read ]

      def index
        notifications = Notification.for_user(current_user.id).recent
        notifications = notifications.unread if params[:unread_only] == "true"
        notifications = notifications.page(params[:page]).per(params[:per_page] || 20)
        serialize_and_paginate(notifications, NotificationsSerializer::Index)
      end

      def show
        render json: @notification, serializer: NotificationsSerializer::Show
      end

      def mark_as_read
        @notification.read!
        render json: @notification, serializer: NotificationsSerializer::Show, status: :ok
      end

      def mark_all_as_read
        Notification.for_user(current_user.id).unread.update_all(read_at: Time.current)
        render json: { message: "All notifications marked as read" }
      end

      private

      def set_notification
        @notification = Notification.find(params[:id])
        authorize_user_access!
      end

      def authorize_user_access!
        render json: { error: "Unauthorized" }, status: :forbidden unless @notification.user_id == current_user.id
      end
    end
  end
end
