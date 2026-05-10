# frozen_string_literal: true


  class Tenant::Members::UsersController < Tenant::BaseController
    include Crud::Configurable
    include TabManageable

    before_action :authenticate_tenant_user!
    before_action :set_current_tenant
    before_action :set_tenant_user, only: %i[show edit update destroy]

    # helper_method :user_config

    # ========================================
    # Configuration
    # ========================================
    crud_config model: TenantUser do |c|
      c.column :name, label: "Name", sortable: true, searchable: true
      c.column :email, label: "Email", sortable: true, searchable: true
      c.column :username, label: "Username", sortable: true, searchable: true
      c.column :phone_number, label: "Phone", sortable: true
      c.column :address, label: "Address"
      c.column :tenant_role, label: "Role", sortable: false

      # Form fields
      c.form_field :name, type: :string, label: "Full Name", placeholder: "Enter full name"
      c.form_field :username, type: :string, label: "Username", placeholder: "Enter username"
      c.form_field :email, type: :email, label: "Email", placeholder: "Enter email"
      c.form_field :phone_number, type: :tel, label: "Phone Number", placeholder: "Enter phone number"
      c.form_field :address, type: :text, label: "Address", placeholder: "Enter address"
      c.form_field :role, type: :select, label: "Role", options: TenantUser::ROLES
      c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
      c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
    end

    # ========================================
    # Actions
    # ========================================

    def index
      # Exclude SuperAdmin users from the list
      base_scope = @tenant.tenant_users.where.not(
        id: @tenant.tenant_users.joins(:roles).where(roles: { name: "SuperAdmin" }).select(:id)
      )
      @q = base_scope.ransack(params[:q])
      @tenant_users = Crud::QueryBuilderService.call(scope: @q.result, params: params)
      @tab = build_tab("tenant_members_tab", active: "user")
    end

    def autocomplete
      base_scope = @tenant.tenant_users.where.not(
        id: @tenant.tenant_users.joins(:roles).where(roles: { name: "SuperAdmin" }).select(:id)
      )

      # Filter by role if specified
      if params[:role].present?
        base_scope = base_scope.joins(:roles).where(roles: { name: params[:role], resource_type: "Tenant", resource_id: @tenant.id })
      end

      @q = base_scope.ransack(email_cont: params[:term])
      @users = @q.result.limit(20).select(:id, :email, :name)

      render json: @users.map { |u| { id: u.id, name: u.email || u.name } }
    end

    def show
      @tab = build_tab("tenant_members_tab", active: "user")
    end

    def new
      @tenant_user = @tenant.tenant_users.build
      @tab = build_tab("tenant_members_tab", active: "user")
    end

    def create
      @tenant_user = @tenant.tenant_users.build
      @tenant_user.assign_attributes(tenant_user_params)
      if @tenant_user.save
        assign_user_role(@tenant_user)
        redirect_to tenant_members_users_path, notice: "Pengguna berhasil dibuat."
      else
        @tab = build_tab("tenant_members_tab", active: "user")
        load_query
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @tab = build_tab("tenant_members_tab", active: "user")
    end

    def update
      if @tenant_user.update(tenant_user_params)
        assign_user_role(@tenant_user)
        redirect_to tenant_members_users_path, notice: "Pengguna berhasil diperbarui."
      else
        @tab = build_tab("tenant_members_tab", active: "user")
        load_query
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @tenant_user.destroy
        redirect_to tenant_members_users_path, notice: "Pengguna berhasil dihapus."
      else
        redirect_to tenant_members_users_path, alert: "Tidak dapat menghapus pengguna."
      end
    end

    private

    def load_query
      base_scope = @tenant.tenant_users.where.not(
        id: @tenant.tenant_users.joins(:roles).where(roles: { name: "SuperAdmin" }).select(:id)
      )
      @q = base_scope.ransack(params[:q])
      @tenant_users = Crud::QueryBuilderService.call(scope: @q.result, params: params)
    end

    def set_current_tenant
      @tenant = current_tenant_user.tenant
    end

    def set_tenant_user
      @tenant_user = @tenant.tenant_users.find(params[:id])
    end

    def tenant_user_params
      attrs = %i[name username email phone_number address]
      attrs += %i[password password_confirmation] if password_required?
      params.require(:tenant_user).permit(*attrs)
    end

    def password_required?
      @tenant_user&.new_record? || params.dig(:tenant_user, :password).present?
    end

    def assign_user_role(user)
      role_name = params.dig(:tenant_user, :role) || "Staff"
      user.assign_tenant_role(role_name, @tenant) if TenantUser::ROLES.include?(role_name)
    end
  end
