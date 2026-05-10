# frozen_string_literal: true

module MenuHelper
  # Core/HQ menu — super-admin navigation
  def core_dashboard_menu
    [
      {
        key: "core_dashboard",
        label: "Dashboard",
        path: core_dashboard_path,
        icon: "fa-gauge",
        always_visible: true
      },
      {
        key: "core_organization",
        label: "Organisation",
        icon: "fa-building",
        submenu: [
          { key: "core_org_tenants", label: "Tenants", path: core_tenants_path },
          { key: "core_org_areas",   label: "Areas",   path: core_areas_path }
        ]
      },
      {
        key: "core_admin",
        label: "Admin",
        icon: "fa-sliders",
        submenu: [
          { key: "core_admin_settings",         label: "Settings",         path: profile_core_settings_path },
          { key: "core_admin_menu_permissions",  label: "Menu Permissions", path: core_menu_permissions_path }
        ]
      }
    ]
  end

  # Tenant menu — branch operations navigation
  def tenant_dashboard_menu
    [
      {
        key: "tenant_dashboard",
        label: "Dashboard",
        path: tenant_dashboard_path,
        icon: "fa-gauge",
        always_visible: true
      },
      {
        key: "tenant_organization",
        label: "Organisation",
        icon: "fa-sitemap",
        submenu: [
          { key: "tenant_org_areas",   label: "Areas",   path: tenant_areas_path },
          { key: "tenant_org_members", label: "Members", path: tenant_members_users_path }
        ]
      }
    ]
  end
end
