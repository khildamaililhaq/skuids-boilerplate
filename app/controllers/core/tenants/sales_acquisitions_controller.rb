# frozen_string_literal: true


class Core::Tenants::SalesAcquisitionsController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :authenticate_core_user!
  before_action :set_tenant
  before_action :set_sales_acquisition, only: %i[show edit update destroy]

  # helper_method :sales_acquisition_config

  # ========================================
  # Configuration
  # ========================================
  crud_config model: SalesAcquisition do |c|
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

  def sales_acquisition_config
    resource_config
  end

  # ========================================
  # Actions
  # ========================================

  def index
    @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
    @q = @tenant.sales_acquisitions.ransack(params[:q])
    @sales_acquisitions = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
    @sales_acquisition = @tenant.sales_acquisitions.build
  end

  def create
    @sales_acquisition = @tenant.sales_acquisitions.build(sales_acquisition_params)
    if @sales_acquisition.save
      redirect_to core_tenant_sales_acquisitions_path(@tenant), notice: "Sales Akuisisi berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
  end

  def update
    if @sales_acquisition.update(sales_acquisition_params)
      redirect_to core_tenant_sales_acquisitions_path(@tenant), notice: "Sales Akuisisi berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_acquisition")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @sales_acquisition.destroy
    redirect_to core_tenant_sales_acquisitions_path(@tenant), notice: "Sales Akuisisi berhasil dihapus."
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
  end

  def set_sales_acquisition
    @sales_acquisition = @tenant.sales_acquisitions.find(params[:id])
  end

  def sales_acquisition_params
    params.require(:sales_acquisition).permit(:name, :email, :username, :phone_number, :address, :password, :password_confirmation)
  end

  # def resource_config
  #   self.class.crud_config
  # end
end
