class Notification < ApplicationRecord
  belongs_to :user
  belongs_to :notifiable, polymorphic: true, optional: true

  validates :message, presence: true

  scope :unread, -> { where(read_at: nil) }
  scope :read, -> { where.not(read_at: nil) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :recent, -> { order(created_at: :desc) }

  def self.ransackable_attributes(auth_object = nil)
    [ "created_at", "id", "message", "notifiable_id", "notifiable_type", "read_at", "updated_at", "user_id" ]
  end

  def self.ransackable_associations(auth_object = nil)
    [ "notifiable", "user" ]
  end

  def read!
    update(read_at: Time.current) unless read?
  end

  def read?
    read_at.present?
  end
end
