# frozen_string_literal: true

# Example: Refactored Tenants Controller using new patterns
module Core
  class TenantsController < ApplicationController
    include Crud::ResourceController

    before_action :authenticate_core_user!

    # Clean DSL-based configuration
    configure_resource Tenant do |config|
      config.column :name, :owner_email, :status, :is_active
      config.sort :name, :owner_email, :status, :is_active, :created_at
      config.search :name_cont, :owner_email_cont
      config.filter :status_eq, options: [
        [ 'New', 'new' ],
        [ 'Active', 'active' ],
        [ 'Inactive', 'inactive' ],
        [ 'Suspended', 'suspended' ]
      ]
      config.filter :is_active_eq, options: [ [ 'Active', true ], [ 'Inactive', false ] ]

      config.label :name, 'Tenant Name'
      config.label :owner_email, 'Owner Email'
      config.label :status, 'Status'
      config.label :is_active, 'Active'
      config.label :name_cont, 'Name'
      config.label :owner_email_cont, 'Email'
      config.label :status_eq, 'Status'
      config.label :is_active_eq, 'Active'
      config.label :created_at, 'Created At'
    end

    # Override show to include tabs
    def show
      super
      setup_tabs
    end

    private

    def setup_tabs
      @q_areas = @tenant.areas.ransack(params[:q])
      @areas = Crud::QueryBuilderService.call(scope: @q_areas.result, params: params)

      @tabs = Crud::TabManager.new(context: self, current_tab: :details) do |tabs|
        tabs.tab :details,
                 title: 'Details',
                 path: core_tenant_path(@tenant),
                 component: Crud::ShowComponent,
                 args: {
                   record: @tenant,
                   showable_columns: [ :name, :owner_email, :status, :is_active ],
                   column_labels: {
                     name: 'Tenant Name',
                     owner_email: 'Owner Email',
                     status: 'Status',
                     is_active: 'Active'
                   },
                   edit_path: edit_core_tenant_path(@tenant),
                   delete_path: core_tenant_path(@tenant),
                   back_path: core_tenants_path
                 }

        tabs.tab :areas,
                 title: 'Areas',
                 path: core_tenant_areas_path(@tenant),
                 component: NestedCrud::IndexComponent,
                 args: {
                   parent: @tenant,
                   records: @areas,
                   resource_name: :area,
                   new_path: new_core_tenant_area_path(@tenant),
                   columns: [ :name, :description ],
                   column_labels: { name: 'Area Name', description: 'Description' },
                   q: @q_areas,
                   searchable_columns: [ :name_cont ],
                   sortable_columns: [ :name, :description, :created_at ],
                   show_path: ->(area) { core_tenant_area_path(@tenant, area) },
                   edit_path: ->(area) { edit_core_tenant_area_path(@tenant, area) },
                   delete_path: ->(area) { core_tenant_area_path(@tenant, area) }
                 }
      end.build
    end

    def collection_scope
      Tenant.all
    end

    def set_resource
      @tenant = Tenant.find(params[:id])
      @record = @tenant
    end

    def resource_params
      params.require(:tenant).permit(:name, :address, :owner_name, :owner_email,
                                     :owner_phone_number, :status, :is_active)
    end

    def resource_path(record)
      core_tenant_path(record)
    end

    def resources_path
      core_tenants_path
    end
  end
end
