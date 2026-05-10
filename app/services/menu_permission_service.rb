class MenuPermissionService < ApplicationService
  option :menu_array
  option :user

  def call
    # SuperAdmin sees everything
    return menu_array if super_admin?

    # Filter based on user type
    if user.is_a?(CoreUser)
      filter_for_core_user
    elsif user.is_a?(TenantUser)
      filter_for_tenant_user
    else
      menu_array # Sales users or others see everything by default
    end
  end

  def filter_for_core_user
    role = user.current_role
    return menu_array unless role # No role, show nothing (or everything based on policy)

    permissions = MenuPermission.for_core(role).visible_only.pluck(:menu_key)

    # If no permissions configured, show everything (backward compatible)
    return menu_array if permissions.empty?

    filter_menu(menu_array, permissions)
  end

  def filter_for_tenant_user
    role = user.tenant_role
    level = user.tenant&.level

    return menu_array unless role && level

    permissions = MenuPermission.for_tenant(level, role).visible_only.pluck(:menu_key)

    # If no permissions configured, show everything (backward compatible)
    return menu_array if permissions.empty?

    filter_menu(menu_array, permissions)
  end

  private

  def super_admin?
    user.is_a?(CoreUser) && user.super_admin?
  end

  def filter_menu(menu_array, visible_keys)
    menu_array.filter_map do |item|
      # Always show items marked as always_visible
      next item if item[:always_visible]

      # Check if this item is visible
      is_visible = visible_keys.include?(item[:key])

      if item[:submenu].present?
        # Recursively filter submenu
        filtered_submenu = filter_menu(item[:submenu], visible_keys)

        # Show parent if it's visible OR if any children are visible
        if is_visible || filtered_submenu.any?
          item.merge(submenu: filtered_submenu)
        else
          nil # Hide parent if not visible and no visible children
        end
      else
        # Leaf item - show if visible
        is_visible ? item : nil
      end
    end
  end
end
