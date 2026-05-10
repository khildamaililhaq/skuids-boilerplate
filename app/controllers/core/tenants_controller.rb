# frozen_string_literal: true

module Core
  class TenantsController < Core::BaseController
    include Crud::Configurable
    include TabManageable

    before_action :authenticate_core_user!
    before_action :set_tenant, only: %i[show edit update destroy]

    # ========================================
    # Configuration - Define once, use everywhere
    # ========================================
    crud_config model: Tenant do |c|
      # Display columns for index/show
      c.column :level, label: "Level", sortable: true, enumerable: true
      c.column :name, label: "Tenant Name", sortable: true, searchable: true
      c.column "parent_tenant.name", label: "Parent Tenant"
      c.column :owner_email, label: "Owner Email", display_on: :show
      c.column :owner_name, label: "Owner Name"
      c.column :owner_phone_number, label: "Owner Phone"
      c.column :address, label: "Address", display_on: :show
      c.column :status, label: "Status", sortable: true, enumerable: true
      c.column :is_active, label: "Active", sortable: true, boolean: true
      c.column :created_at, label: "Created At", sortable: true, datetime: true

      # Filters
      c.filter :status, label: "Status", type: :select, options: [
        [ "New", "new" ],
        [ "Active", "active" ],
        [ "Inactive", "inactive" ],
        [ "Suspended", "suspended" ]
      ]
      c.filter :is_active, label: "Active", type: :select, options: [ [ "Active", true ], [ "Inactive", false ] ]
      c.filter :created_at, label: "Created At", type: :date_range

      # Form fields - Define once, used in new AND edit
      c.form_field :level, type: :select, label: "Level",
                   options: Tenant.levels, prompt: "Select level"
      c.form_field :parent_tenant_id, type: :select, label: "Parent Tenant",
                   options: -> { Tenant.where(level: [ :hj, :licensed ]).pluck(:name, :id) }, prompt: "None (Root tenant)"
      c.form_field :name, type: :string, label: "Tenant Name", placeholder: "Enter tenant name"
      c.form_field :address, type: :string, label: "Address", placeholder: "Enter address"
      c.form_field :owner_name, type: :string, label: "Owner Name", placeholder: "Enter owner name"
      c.form_field :owner_email, type: :email, label: "Owner Email", placeholder: "Enter owner email"
      c.form_field :owner_phone_number, type: :phone, label: "Owner Phone", placeholder: "Enter phone number"
      c.form_field :status, type: :select, label: "Status",
                   options: %w[new active inactive suspended], prompt: "Select status"
      c.form_field :is_active, type: :boolean, label: "Active", use_only: :edit
    end

    # ========================================
    # Actions - Keep thin, delegate to config
    # ========================================

    def autocomplete
      @q = Tenant.ransack(name_cont: params[:term])
      @tenants = @q.result.limit(5).select(:id, :name)

      render json: @tenants.select(:id, :name)
    end

    def index
      base_scope = policy_scope_for_index.where.not(level: :reseller)
      @q = base_scope.ransack(params[:q])
      @tenants = Crud::QueryBuilderService.call(scope: @q.result, params: params)
    end

    def show
      @tab = build_tab("tenants_show_tab", active: "detail")
    end

    def new
      @tenant = Tenant.new
    end

    def create
      @tenant = Tenant.new(tenant_params)
      if @tenant.save
        redirect_to core_tenants_path, notice: "Tenant berhasil dibuat.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @tab = build_tab("tenants_edit_tab", active: "general")
    end

    def update
      permitted_params = tenant_params

      if @tenant.update(permitted_params)
        respond_update_success(
          record: @tenant,
          permitted_params: permitted_params,
          success_message: "Tenant berhasil diperbarui.",
          html_redirect_path: core_tenants_path
        )
      else
        @tab = build_tab("tenants_edit_tab", active: "general")
        respond_update_failure(
          record: @tenant,
          error_message: "Gagal memperbarui tenant."
        )
      end
    end

    def destroy
      if @tenant.destroy
        redirect_to core_tenants_url, notice: "Tenant berhasil dihapus.", status: :see_other
      else
        redirect_back fallback_location: core_tenant_path(@tenant),
                      alert: "Gagal menghapus tenant. Mungkin masih memiliki data terkait."
      end
    end

    private

    def set_tenant
      @tenant = Tenant.find(params[:id])
    end

    def tenant_params
      params.require(:tenant).permit(:name, :address, :owner_name, :owner_email, :level,
                                     :owner_phone_number, :status, :is_active, :parent_tenant_id)
    end
  end
end
