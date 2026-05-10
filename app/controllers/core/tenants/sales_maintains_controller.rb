# frozen_string_literal: true


class Core::Tenants::SalesMaintainsController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :set_tenant
  before_action :set_sales_maintain, only: %i[show edit update destroy]

  # ========================================
  # Configuration
  # ========================================
  crud_config model: SalesMaintain do |c|
    c.column :name, label: "Name", sortable: true, searchable: true
    c.column :email, label: "Email", sortable: true, searchable: true
    c.column :username, label: "Username", sortable: true, searchable: true
    c.column :phone_number, label: "Phone", sortable: true
    c.column :address, label: "Address"
    c.column :area_names, label: "Areas"

    # Form fields
    c.form_field :name, type: :string, label: "Full Name", placeholder: "Enter full name"
    c.form_field :username, type: :string, label: "Username", placeholder: "Enter username"
    c.form_field :email, type: :email, label: "Email", placeholder: "Enter email"
    c.form_field :phone_number, type: :tel, label: "Phone Number", placeholder: "Enter phone number"
    c.form_field :address, type: :text, label: "Address", placeholder: "Enter address"
    c.form_field :area_ids, type: :searchable_checklist, label: "Assigned Areas",
      route: ->(record) { "/core/tenants/#{record.tenant_id}/areas/autocomplete" },
      placeholder: "Search for areas...", multiple: true
    c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
    c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
  end

  def sales_maintain_config
    resource_config
  end

  # ========================================
  # Actions
  # ========================================

  def index
    @tab = build_tab("tenants_show_tab", active: "sales_maintain")
    @q = @tenant.sales_maintains.includes(:areas).ransack(params[:q])
    @sales_maintains = Crud::QueryBuilderService.call(scope: @q.result, params: params).includes(:areas)
  end

  def areas_autocomplete
    @areas = @tenant.areas.ransack(name_cont: params[:term]).result.limit(20).select(:id, :name)
    render json: @areas.map { |a| { id: a.id, name: a.name } }
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "sales_maintain")
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "sales_maintain")
    @sales_maintain = @tenant.sales_maintains.build
  end

  def create
    permitted_params = sales_maintain_params
    area_ids = permitted_params.delete(:area_ids)
    @sales_maintain = @tenant.sales_maintains.build(permitted_params)
    area_ids&.reject!(&:blank?)
    if @sales_maintain.save
      @sales_maintain.area_ids = area_ids
      @sales_maintain.save
      redirect_to core_tenant_sales_maintains_path(@tenant), notice: "Sales Maintain berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_maintain")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "sales_maintain")
  end

  def update
    permitted_params = sales_maintain_params
    area_ids = permitted_params.delete(:area_ids)
    area_ids&.reject!(&:blank?)
    @sales_maintain.area_ids = area_ids
    if @sales_maintain.update(permitted_params)
      redirect_to core_tenant_sales_maintains_path(@tenant), notice: "Sales Maintain berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "sales_maintain")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @sales_maintain.destroy
    redirect_to core_tenant_sales_maintains_path(@tenant), notice: "Sales Maintain berhasil dihapus."
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
  end

  def set_sales_maintain
    @sales_maintain = @tenant.sales_maintains.find(params[:id])
  end

  def sales_maintain_params
    params.require(:sales_maintain).permit(:name, :username, :email, :phone_number, :address, :password, :password_confirmation, area_ids: [])
  end
end
