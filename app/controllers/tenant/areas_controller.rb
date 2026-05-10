# frozen_string_literal: true

class Tenant::AreasController < Tenant::BaseController
  include Crud::Configurable

  before_action :authenticate_tenant_user!
  before_action :set_current_tenant
  before_action :set_area, only: %i[show edit update destroy]

  helper_method :area_config

  # ========================================
  # Configuration
  # ========================================
  crud_config model: Area do |c|
    c.column :name, label: "Area Name", sortable: true, searchable: true
    c.column :description, label: "Description"
    c.column :sales_target, label: "Sales Target", sortable: true
    c.column :created_at, label: "Created At", sortable: true, datetime: true, display_on: :show

    # Form fields
    c.form_field :name, type: :string, label: "Area Name",
      options: { placeholder: "Enter area name" }
    c.form_field :description, type: :text, label: "Description",
      options: { placeholder: "Enter description", rows: 4 }
    c.form_field :sales_target, type: :integer, label: "Sales Target (Monthly)",
      options: { placeholder: "Enter sales target (monthly)" }
  end

  def area_config
    resource_config
  end

  # ========================================
  # Actions
  # ========================================

  def index
    @q = @tenant.areas.ransack(params[:q])
    @areas = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end

  def autocomplete
    @q = @tenant.areas.ransack(name_cont: params[:term])
    @areas = @q.result.limit(20).select(:id, :name)

    render json: @areas.map { |area| { id: area.id, name: area.name } }
  end

  def show
  end

  def new
    @area = @tenant.areas.build
  end

  def create
    @area = @tenant.areas.build(area_params)
    if @area.save
      redirect_to tenant_areas_path, notice: "Area berhasil dibuat.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @area.update(area_params)
      redirect_to tenant_areas_path, notice: "Area berhasil diperbarui.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @area.destroy
      redirect_to tenant_areas_url, notice: "Area berhasil dihapus.", status: :see_other
    else
      redirect_to tenant_areas_url, alert: "Tidak dapat menghapus wilayah."
    end
  end

  private

  def set_current_tenant
    @tenant = current_tenant_user.tenant
  end

  def set_area
    @area = @tenant.areas.find(params[:id])
  end

  def area_params
    params.require(:area).permit(:name, :description, :sales_target)
  end
end
