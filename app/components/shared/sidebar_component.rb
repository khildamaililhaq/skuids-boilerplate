# frozen_string_literal: true

class Shared::SidebarComponent < ViewComponent::Base
  include Devise::Controllers::Helpers

  def initialize(menu:, current_path:, current_user: nil, context: :core)
    filtered_menu = filter_menu_by_permissions(menu, current_user)
    @menu = mark_active(filtered_menu, current_path)
    @context = context
  end

  def current_user
    helpers.current_core_user || helpers.current_tenant_user
  end

  def current_tenant
    helpers.current_tenant_user&.tenant
  end

  def in_tenant_scope?
    helpers.current_tenant_user.present?
  end

  private

  def filter_menu_by_permissions(menu, user)
    return menu unless user

    MenuPermissionService.call(menu_array: menu, user: user)
  end

  # Recursively mark active menu/submenu based on current_path
  def mark_active(menu, current_path)
    menu.map do |item|
      new_item = item.dup
      if new_item[:submenu]
        new_item[:submenu] = mark_active(new_item[:submenu], current_path)
        new_item[:active] = new_item[:submenu].any? { |sub| sub[:active] }
      else
        # More precise path matching
        new_item[:active] = if new_item[:path] == "#"
          false
        elsif current_path == new_item[:path]
          true
        elsif new_item[:path].present?
          # Check if current path starts with menu path followed by / or is the same
          # This prevents /tenant/areas from matching /tenant/outlets
          path_pattern = Regexp.escape(new_item[:path])
          current_path.match?(/\A#{path_pattern}(\/|\z)/)
        else
          false
        end
      end
      new_item
    end
  end
end
