# frozen_string_literal: true

class NotificationsSerializer::Index < ApplicationSerializer
  attributes :id, :user_id, :message, :read, :notifiable_type, :created_at

  def read
    object.read_at.present?
  end
end
