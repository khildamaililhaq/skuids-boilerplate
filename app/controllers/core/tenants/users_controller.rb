# frozen_string_literal: true


class Core::Tenants::UsersController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :set_tenant
  before_action :set_tenant_user, only: %i[show edit update destroy]

  crud_config model: TenantUser do |c|
    c.column :name, label: "Name", sortable: true, searchable: true
    c.column :email, label: "Email", sortable: true, searchable: true
    c.column :username, label: "Username", sortable: true, searchable: true
    c.column :phone_number, label: "Phone", sortable: true
    c.column :address, label: "Address", sortable: false, searchable: false
    c.column :tenant_role, label: "Role", sortable: false, searchable: false

    c.form_field :name, type: :string, label: "Full Name", placeholder: "Enter full name"
    c.form_field :username, type: :string, label: "Username", placeholder: "Enter username"
    c.form_field :email, type: :email, label: "Email", placeholder: "Enter email"
    c.form_field :phone_number, type: :tel, label: "Phone Number", placeholder: "Enter phone number"
    c.form_field :address, type: :text, label: "Address", placeholder: "Enter address"
    c.form_field :tenant_role, type: :select, label: "Role", options: TenantUser::ROLES
    c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
    c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
  end

  def index
    @tab = build_tab("tenants_show_tab", active: "user")
    @q = @tenant.tenant_users.ransack(params[:q])
    @tenant_users = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "user")
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "user")
    @tenant_user = @tenant.tenant_users.build
  end

  def create
    @tenant_user = @tenant.tenant_users.build
    @tenant_user.assign_attributes(tenant_user_params)
    if @tenant_user.save
      assign_user_role(@tenant_user)
      redirect_to core_tenant_users_path(@tenant), notice: "Pengguna berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "user")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "user")
  end

  def update
    if @tenant_user.update(tenant_user_params)
      assign_user_role(@tenant_user)
      redirect_to core_tenant_users_path(@tenant), notice: "Pengguna berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "user")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @tenant_user.destroy
      redirect_to core_tenant_users_path(@tenant), notice: "Pengguna berhasil dihapus."
    else
      redirect_to core_tenant_users_path(@tenant), alert: "Tidak dapat menghapus pengguna. Silakan coba lagi."
    end
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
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
    role_name = params.dig(:tenant_user, :tenant_role) || "Staff"
    user.assign_tenant_role(role_name, @tenant) if TenantUser::ROLES.include?(role_name)
  end
end
