# frozen_string_literal: true


class Core::Tenants::SalesDeliveriesController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :authenticate_core_user!
  before_action :set_tenant
  before_action :set_sales_delivery, only: %i[show edit update destroy]

  # ========================================
  # Configuration
  # ========================================
  crud_config model: SalesDelivery do |c|
    c.column :name, label: "Name", sortable: true, searchable: true
    c.column :email, label: "Email", sortable: true, searchable: true
    c.column :username, label: "Username", sortable: true, searchable: true
    c.column :phone_number, label: "Phone", sortable: true
    c.column :address, label: "Address"
    c.column "area.name", label: "Area", sortable: false

    # Form fields
    c.form_field :name, type: :string, label: "Full Name", placeholder: "Enter full name"
    c.form_field :username, type: :string, label: "Username", placeholder: "Enter username"
    c.form_field :email, type: :email, label: "Email", placeholder: "Enter email"
    c.form_field :phone_number, type: :tel, label: "Phone Number", placeholder: "Enter phone number"
    c.form_field :address, type: :text, label: "Address", placeholder: "Enter address"
    c.form_field :area_id, type: :searchable_select, label: "Area",
      route: ->(record) { "/core/tenants/#{record.tenant_id}/areas/autocomplete" },
      placeholder: "Search for an area...",
      selected_text_method: "area.name", required: true
    c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
    c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
  end

  def sales_delivery_config
    resource_config
  end

  # ========================================
  # Actions
  # ========================================

  def index
    @tab = build_tab("tenants_show_tab", active: "sales_delivery")
    @q = @tenant.sales_deliveries.ransack(params[:q])
    @sales_deliveries = Crud::QueryBuilderService.call(scope: @q.result, params: params).includes(:area)
  end

  def areas_autocomplete
    @areas = Area.ransack(name_cont: params[:term]).result.limit(20).select(:id, :name)
    render json: @areas.map { |a| { id: a.id, name: a.name } }
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "sales_delivery")
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "sales_delivery")
    @sales_delivery = @tenant.sales_deliveries.build
  end

  def create
    @sales_delivery = @tenant.sales_deliveries.build(sales_delivery_params)
    if @sales_delivery.save
      redirect_to core_tenant_sales_deliveries_path(@tenant), notice: "Sales Pengiriman berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_delivery")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "sales_delivery")
  end

  def update
    if @sales_delivery.update(sales_delivery_params)
      redirect_to core_tenant_sales_deliveries_path(@tenant), notice: "Sales Pengiriman berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_delivery")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @sales_delivery.destroy
    redirect_to core_tenant_sales_deliveries_path(@tenant), notice: "Sales Pengiriman berhasil dihapus."
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
  end

  def set_sales_delivery
    @sales_delivery = @tenant.sales_deliveries.find(params[:id])
  end

  def sales_delivery_params
    params.require(:sales_delivery).permit(:name, :username, :email, :phone_number, :address, :area_id, :password, :password_confirmation)
  end
end
