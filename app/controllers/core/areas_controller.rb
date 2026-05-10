# frozen_string_literal: true

module Core
  class AreasController < Core::BaseController
    include Crud::Configurable

    before_action :set_area, only: %i[show edit update destroy]

    helper_method :area_config

    # Override index_component_args to disable Create button
    def index_component_args(**overrides)
      super(show_new_button: false, **overrides)
    end

    # ========================================
    # Configuration
    # ========================================
    crud_config model: Area do |c|
      c.column :name, label: "Area Name", sortable: true, searchable: true
      c.column :description, label: "Description"
      c.column "tenant.name", label: "Tenant", sortable: true
      c.column :is_active, label: "Active", sortable: true, boolean: true
      c.column :created_at, label: "Created At", sortable: true, datetime: true, display_on: :show

      c.filter :is_active, label: "Active", type: :select, options: [ [ "Active", true ], [ "Inactive", false ] ]
      c.filter :tenant_id, label: "Tenant", type: :searchable_select, route: "/core/tenants/autocomplete",
        placeholder: "Search for a tenant..."

      # Form fields
      c.form_field :name, type: :string, label: "Area Name",
        options: { placeholder: "Enter area name" }
      c.form_field :description, type: :text, label: "Description",
        options: { placeholder: "Enter description", rows: 4 }
    end

    def area_config
      resource_config
    end

    # ========================================
    # Actions
    # ========================================

    def index
      base_scope = policy_scope_for_index
      @q = base_scope.ransack(params[:q])
      @areas = Crud::QueryBuilderService.call(scope: @q.result, params: params).includes(:tenant)
    end

    def autocomplete
      @q = policy_scope_for_index.ransack(name_or_tenant_name_cont: params[:term])
      @areas = @q.result.limit(20).includes(:tenant).select(:id, :name, :tenant_id)

      render json: @areas.map { |area| { id: area.id, name: area.name, tenant_name: area.tenant&.name } }
    end

    def show
    end

    def edit
    end

    def update
      if @area.update(area_params)
        respond_update_success(
          record: @area,
          permitted_params: area_params,
          success_message: "Area berhasil diperbarui.",
          html_redirect_path: core_areas_path
        )
      else
        respond_update_failure(
          record: @area,
          error_message: "Gagal memperbarui area."
        )
      end
    end

    def destroy
      @area.destroy
      redirect_to core_areas_path, notice: "Area berhasil dihapus.", status: :see_other
    end

    private

    def set_area
      @area = Area.find(params[:id])
    end

    def area_params
      params.require(:area).permit(:name, :description, :tenant_id, :is_active)
    end
  end
end
