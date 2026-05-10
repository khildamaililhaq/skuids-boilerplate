# frozen_string_literal: true

  class Tenant::Members::SalesDeliveriesController < Tenant::BaseController
    include Crud::Configurable
    include TabManageable

    before_action :authenticate_tenant_user!
    before_action :set_current_tenant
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
        route: "/tenant/areas/autocomplete", placeholder: "Search for an area...",
        selected_text_method: "area.name", required: true
      c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
      c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
    end

    # ========================================
    # Actions
    # ========================================

    def index
      @q = @tenant.sales_deliveries.ransack(params[:q])
      @sales_deliveries = Crud::QueryBuilderService.call(scope: @q.result, params: params)
      @tab = build_tab("tenant_members_tab", active: "sales_delivery")
    end

    def autocomplete
      @q = @tenant.sales_deliveries.ransack(email_cont: params[:term])
      @users = @q.result.limit(20).select(:id, :email, :name)
      render json: @users.map { |u| { id: u.id, name: u.email || u.name } }
    end

    def areas_autocomplete
      @areas = Area.ransack(name_cont: params[:term]).result.limit(20).select(:id, :name)
      render json: @areas.map { |a| { id: a.id, name: a.name } }
    end

    def show
      @tab = build_tab("tenant_members_tab", active: "sales_delivery")
    end

    def new
      @sales_delivery = @tenant.sales_deliveries.build
      @tab = build_tab("tenant_members_tab", active: "sales_delivery")
    end

    def create
      @sales_delivery = @tenant.sales_deliveries.build(sales_delivery_params)
      if @sales_delivery.save
        redirect_to tenant_members_sales_deliveries_path, notice: "Sales Pengiriman berhasil dibuat."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_delivery")
        load_query
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @tab = build_tab("tenant_members_tab", active: "sales_delivery")
    end

    def update
      if @sales_delivery.update(sales_delivery_params)
        redirect_to tenant_members_sales_deliveries_path, notice: "Sales Pengiriman berhasil diperbarui."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_delivery")
        load_query
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @sales_delivery.destroy
        redirect_to tenant_members_sales_deliveries_path, notice: "Sales Pengiriman berhasil dihapus."
      else
        redirect_to tenant_members_sales_deliveries_path, alert: "Tidak dapat menghapus Sales Pengiriman."
      end
    end

    private

    def load_query
      @q = @tenant.sales_deliveries.ransack(params[:q])
      @sales_deliveries = Crud::QueryBuilderService.call(scope: @q.result, params: params)
    end

    def set_current_tenant
      @tenant = current_tenant_user.tenant
    end

    def set_sales_delivery
      @sales_delivery = @tenant.sales_deliveries.find(params[:id])
    end

    def sales_delivery_params
      attrs = %i[name username email phone_number address area_id]
      attrs += %i[password password_confirmation] if password_required?
      params.require(:sales_delivery).permit(*attrs)
    end

    def password_required?
      @sales_delivery&.new_record? || params.dig(:sales_delivery, :password).present?
    end
  end
