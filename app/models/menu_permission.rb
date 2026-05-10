class MenuPermission < ApplicationRecord
  # Self-associations for parent-child relationships
  # Parent-child uses menu_key, not database ID
  has_many :children, class_name: "MenuPermission", foreign_key: "parent_menu_key", primary_key: "menu_key", dependent: :nullify
  belongs_to :parent, class_name: "MenuPermission", foreign_key: "parent_menu_key", primary_key: "menu_key", optional: true

  # Validations
  validates :user_type, presence: true, inclusion: { in: %w[CoreUser TenantUser] }
  validates :role, presence: true
  validates :menu_key, presence: true
  validates :visible, inclusion: { in: [ true, false ] }

  # Validate tenant_level based on user_type
  validate :tenant_level_validation

  # Scopes
  scope :for_core, ->(role) { where(user_type: "CoreUser", role: role, tenant_level: nil) }
  scope :for_tenant, ->(level, role) { where(user_type: "TenantUser", role: role, tenant_level: level) }
  scope :visible_only, -> { where(visible: true) }
  scope :parent_items, -> { where(parent_menu_key: nil) }

  def self.ransackable_attributes(auth_object = nil)
    %w[user_type role tenant_level menu_key parent_menu_key visible created_at updated_at]
  end

  # When parent is unchecked, cascade to all children
  def toggle_children_visibility(visible)
    children.each do |child|
      child.update(visible: visible)
      child.toggle_children_visibility(visible)
    end
  end

  # Check if parent is enabled
  def parent_enabled?
    return true if parent.nil?
    parent.visible? && parent.parent_enabled?
  end

  private

  def tenant_level_validation
    if user_type == "CoreUser" && tenant_level.present?
      errors.add(:tenant_level, "must be nil for CoreUser")
    elsif user_type == "TenantUser" && tenant_level.blank?
      errors.add(:tenant_level, "must be present for TenantUser")
    end
  end
end
