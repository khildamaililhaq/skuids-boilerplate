# frozen_string_literal: true

class NotificationsSerializer::Show < ApplicationSerializer
  attributes :id, :user_id, :message, :read, :notifiable_type, :notifiable_id,
             :notifiable, :created_at, :updated_at

  def read
    object.read_at.present?
  end

  def notifiable
    {
      id: object.notifiable&.id,
      name: object.notifiable.respond_to?(:name) ? object.notifiable.name : nil,
      type: object.notifiable_type
    }
  end
end
