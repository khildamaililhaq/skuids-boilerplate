class Core::MenuPermissionsController < Core::BaseController
  before_action :authenticate_core_user!
  include MenuHelper

  def index
    authorize MenuPermission
    @core_roles = CoreUser::ROLES
    @tenant_roles = TenantUser::ROLES
    @tenant_levels = Tenant.levels.keys
    @core_menu_structure = build_menu_tree(core_dashboard_menu)
    @tenant_menu_structure = build_menu_tree(tenant_dashboard_menu)

    # Build permissions hash for easy lookup
    core_perms = MenuPermission.where(user_type: "CoreUser")
    @core_permissions = {}
    core_perms.each do |perm|
      key = "#{perm.role}_#{perm.menu_key}"
      @core_permissions[key] = perm
    end

    tenant_perms = MenuPermission.where(user_type: "TenantUser")
    @tenant_permissions = {}
    tenant_perms.each do |perm|
      key = "#{perm.tenant_level}_#{perm.role}_#{perm.menu_key}"
      @tenant_permissions[key] = perm
    end
  end

  def update
    authorize MenuPermission

    begin
      ActiveRecord::Base.transaction do
        # Clear existing permissions
        MenuPermission.delete_all

        # Create CoreUser permissions with hierarchy
        if params[:core_permissions].present?
          params[:core_permissions].each do |role, menu_data|
            process_menu_hierarchy(menu_data, nil, role, nil, "CoreUser")
          end
        end

        # Create TenantUser permissions with hierarchy
        if params[:tenant_permissions].present?
          params[:tenant_permissions].each do |tenant_level, roles_data|
            roles_data.each do |role, menu_data|
              process_menu_hierarchy(menu_data, nil, role, tenant_level, "TenantUser")
            end
          end
        end
      end

      redirect_to core_menu_permissions_path(tab: params[:active_tab]), notice: "Izin menu berhasil diperbarui", status: :see_other
    rescue => e
      redirect_to core_menu_permissions_path(tab: params[:active_tab]), alert: "Gagal memperbarui izin: #{e.message}"
    end
  end

  private

  def build_menu_tree(menu_array, parent_key = nil)
    menu_array.map do |item|
      {
        key: item[:key],
        label: item[:label],
        parent_key: parent_key,
        is_parent: item[:submenu].present?,
        always_visible: item[:always_visible],
        children: item[:submenu].present? ? build_menu_tree(item[:submenu], item[:key]) : []
      }
    end
  end

  def process_menu_hierarchy(menu_data, parent_key, role, tenant_level, user_type)
    menu_data.each do |menu_key, children_data|
      # Create permission for this menu item if checked
      MenuPermission.create!(
        user_type: user_type,
        role: role,
        tenant_level: tenant_level,
        menu_key: menu_key,
        parent_menu_key: parent_key,
        visible: true
      )

      # If there are nested children checkboxes, process them recursively
      if children_data.is_a?(Hash)
        process_menu_hierarchy(children_data, menu_key, role, tenant_level, user_type)
      end
    end
  end
end
