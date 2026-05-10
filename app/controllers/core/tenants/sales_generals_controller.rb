# frozen_string_literal: true


class Core::Tenants::SalesGeneralsController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :set_tenant
  before_action :set_sales_general, only: %i[show edit update destroy]

  # ========================================
  # Configuration
  # ========================================
  crud_config model: SalesGeneral do |c|
    c.column :name, label: "Name", sortable: true, searchable: true
    c.column :email, label: "Email", sortable: true, searchable: true
    c.column :username, label: "Username", sortable: true, searchable: true
    c.column :phone_number, label: "Phone", sortable: true
    c.column :address, label: "Address"

    # Form fields
    c.form_field :name, type: :string, label: "Full Name", placeholder: "Enter full name"
    c.form_field :username, type: :string, label: "Username", placeholder: "Enter username"
    c.form_field :email, type: :email, label: "Email", placeholder: "Enter email"
    c.form_field :phone_number, type: :tel, label: "Phone Number", placeholder: "Enter phone number"
    c.form_field :address, type: :text, label: "Address", placeholder: "Enter address"
    c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
    c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
  end

  def sales_general_config
    resource_config
  end

  # ========================================
  # Actions
  # ========================================

  def index
    @tab = build_tab("tenants_show_tab", active: "sales_general")
    @q = @tenant.sales_generals.ransack(params[:q])
    @sales_generals = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "sales_general")
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "sales_general")
    @sales_general = @tenant.sales_generals.build
  end

  def create
    @sales_general = @tenant.sales_generals.build(sales_general_params)
    if @sales_general.save
      redirect_to core_tenant_sales_generals_path(@tenant), notice: "Sales General berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_general")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "sales_general")
  end

  def update
    if @sales_general.update(sales_general_params)
      redirect_to core_tenant_sales_generals_path(@tenant), notice: "Sales General berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_general")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @sales_general.destroy
    redirect_to core_tenant_sales_generals_path(@tenant), notice: "Sales General berhasil dihapus."
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
  end

  def set_sales_general
    @sales_general = @tenant.sales_generals.find(params[:id])
  end

  def sales_general_params
    params.require(:sales_general).permit(:name, :username, :email, :phone_number, :address, :password, :password_confirmation)
  end
end
