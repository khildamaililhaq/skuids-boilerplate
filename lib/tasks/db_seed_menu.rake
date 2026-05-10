namespace :db do
  namespace :seed do
    desc "Seed menu permissions idempotently"
    task menu: :environment do
      puts "Seeding menu permissions..."

      # Menu hierarchy matching MenuHelper#core_dashboard_menu
      core_menu_hierarchy = {
        "core_dashboard"             => nil,
        "core_organization"          => nil,
        "core_org_tenants"           => "core_organization",
        "core_org_areas"             => "core_organization",
        "core_admin"                 => nil,
        "core_admin_settings"        => "core_admin",
        "core_admin_menu_permissions" => "core_admin"
      }

      # Menu hierarchy matching MenuHelper#tenant_dashboard_menu
      tenant_menu_hierarchy = {
        "tenant_dashboard"           => nil,
        "tenant_organization"        => nil,
        "tenant_org_areas"           => "tenant_organization",
        "tenant_org_members"         => "tenant_organization"
      }

      core_roles   = CoreUser::ROLES - [ "SuperAdmin" ]   # SuperAdmin sees all, skip seeding
      tenant_roles = TenantUser::ROLES - [ "SuperAdmin" ]
      tenant_levels = Tenant.levels.keys

      # Seed CoreUser permissions
      core_roles.each do |role|
        core_menu_hierarchy.each do |menu_key, parent_key|
          permission = MenuPermission.find_or_initialize_by(
            user_type: "CoreUser",
            role: role,
            tenant_level: nil,
            menu_key: menu_key
          )
          permission.parent_menu_key = parent_key
          permission.visible = true if permission.new_record?
          permission.save!
        end
        puts "  ✓ CoreUser #{role}: #{core_menu_hierarchy.size} menu items seeded"
      end

      # Seed TenantUser permissions
      tenant_roles.each do |role|
        tenant_levels.each do |level|
          tenant_menu_hierarchy.each do |menu_key, parent_key|
            permission = MenuPermission.find_or_initialize_by(
              user_type: "TenantUser",
              role: role,
              tenant_level: level,
              menu_key: menu_key
            )
            permission.parent_menu_key = parent_key
            permission.visible = true if permission.new_record?
            permission.save!
          end
          puts "  ✓ TenantUser #{level} - #{role}: #{tenant_menu_hierarchy.size} menu items seeded"
        end
      end

      # Remove orphaned permissions that are no longer in the hierarchy
      valid_core_keys   = core_menu_hierarchy.keys
      valid_tenant_keys = tenant_menu_hierarchy.keys

      MenuPermission.where(user_type: "CoreUser").where.not(menu_key: valid_core_keys).destroy_all
      MenuPermission.where(user_type: "TenantUser").where.not(menu_key: valid_tenant_keys).destroy_all

      puts "✓ Menu permissions seeded successfully."
    end
  end
end
