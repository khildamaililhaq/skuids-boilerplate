# frozen_string_literal: true


class Core::Tenants::AreasController < Core::BaseController
  include Crud::Configurable
  include TabManageable

  before_action :set_tenant
  before_action :set_area, only: %i[show edit update destroy]

  # ========================================
  # Configuration
  # ========================================
  crud_config model: Area do |c|
    c.column :name, label: "Area Name", sortable: true, searchable: true
    c.column :description, label: "Description", sortable: true

    c.form_field :name, type: :string, label: "Area Name", placeholder: "Enter area name"
    c.form_field :description, type: :text, label: "Description", placeholder: "Enter description"
  end

  def index
    @tab = build_tab("tenants_show_tab", active: "area")
    @q = @tenant.areas.ransack(params[:q])
    @areas = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def autocomplete
    @q = @tenant.areas.ransack(name_cont: params[:term])
    @areas = @q.result.limit(20).select(:id, :name)

    render json: @areas.map { |area| { id: area.id, name: area.name } }
  end

  def show
    @tab = build_tab("tenants_show_tab", active: "area")
    @area = @tenant.areas.find(params[:id])
  end

  def new
    @tab = build_tab("tenants_show_tab", active: "area")
    @area = @tenant.areas.build
  end

  def create
    @area = @tenant.areas.build(area_params)
    if @area.save
      redirect_to core_tenant_areas_path(@tenant), notice: "Wilayah berhasil dibuat."
    else
      @tab = build_tab("tenants_show_tab", active: "area")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @tab = build_tab("tenants_show_tab", active: "area")
    @area = @tenant.areas.find(params[:id])
  end

  def update
    @area = @tenant.areas.find(params[:id])
    if @area.update(area_params)
      redirect_to core_tenant_areas_path(@tenant), notice: "Wilayah berhasil diperbarui."
    else
      @tab = build_tab("tenants_show_tab", active: "area")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @area = @tenant.areas.find(params[:id])
    if @area.destroy
      redirect_to core_tenant_areas_path(@tenant), notice: "Wilayah berhasil dihapus."
    else
      redirect_back fallback_location: core_tenant_areas_path(@tenant), alert: "Could not delete area."
    end
  end

  private

  def set_tenant
    @tenant = Tenant.find(params[:tenant_id])
  end

  def set_area
    @area = @tenant.areas.find(params[:id])
  end

  def area_params
    params.require(:area).permit(:name, :description)
  end
end
