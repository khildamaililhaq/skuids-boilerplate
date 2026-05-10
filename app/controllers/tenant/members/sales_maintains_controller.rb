# frozen_string_literal: true


  class Tenant::Members::SalesMaintainsController < Tenant::BaseController
    include Crud::Configurable
    include TabManageable

    before_action :authenticate_tenant_user!
    before_action :set_current_tenant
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
      c.form_field :area_ids, type: :searchable_checklist, label: "Assigned Areas", route: "/tenant/members/sales_maintains/areas_autocomplete", placeholder: "Search for areas...", multiple: true
      c.form_field :password, type: :password, label: "Password", placeholder: "Enter password (leave blank to keep current)"
      c.form_field :password_confirmation, type: :password, label: "Confirm Password", placeholder: "Confirm password"
    end

    # ========================================
    # Actions
    # ========================================

    def index
      @q = @tenant.sales_maintains.includes(:areas).ransack(params[:q])
      @sales_maintains = Crud::QueryBuilderService.call(scope: @q.result, params: params)
      @tab = build_tab("tenant_members_tab", active: "sales_maintain")
    end

    def autocomplete
      @q = @tenant.sales_maintains.ransack(email_cont: params[:term])
      @users = @q.result.limit(20).select(:id, :email, :name)
      render json: @users.map { |u| { id: u.id, name: u.email || u.name } }
    end

    def areas_autocomplete
      @areas = @tenant.areas.ransack(name_cont: params[:term]).result.limit(20).select(:id, :name)
      render json: @areas.map { |a| { id: a.id, name: a.name } }
    end

    def show
      @tab = build_tab("tenant_members_tab", active: "sales_maintain")
    end

    def new
      @sales_maintain = @tenant.sales_maintains.build
      @tab = build_tab("tenant_members_tab", active: "sales_maintain")
    end

    def create
      # Separate area_ids from the rest of the parameters
      permitted_params = sales_maintain_params
      area_ids = permitted_params.delete(:area_ids)

      @sales_maintain = @tenant.sales_maintains.build(permitted_params)

      area_ids&.reject!(&:blank?)

      if @sales_maintain.save
        # Now assign area_ids so join records have a valid user_id
        @sales_maintain.area_ids = area_ids
        @sales_maintain.save
        redirect_to tenant_members_sales_maintains_path, notice: "Sales Maintain berhasil dibuat."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_maintain")
        load_query
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @tab = build_tab("tenant_members_tab", active: "sales_maintain")
    end

    def update
      # Separate area_ids from the rest of the parameters
      permitted_params = sales_maintain_params
      area_ids = permitted_params.delete(:area_ids)

      # Clean up area_ids, removing any blank values that might be sent by the form
      area_ids&.reject!(&:blank?)

      @sales_maintain.area_ids = area_ids

      if @sales_maintain.update(permitted_params)
        redirect_to tenant_members_sales_maintains_path, notice: "Sales Maintain berhasil diperbarui."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_maintain")
        load_query
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @sales_maintain.destroy
        redirect_to tenant_members_sales_maintains_path, notice: "Sales Maintain berhasil dihapus."
      else
        redirect_to tenant_members_sales_maintains_path, alert: "Tidak dapat menghapus Sales Maintain."
      end
    end

    private

    def load_query
      @q = @tenant.sales_maintains.includes(:areas).ransack(params[:q])
      @sales_maintains = Crud::QueryBuilderService.call(scope: @q.result, params: params)
    end

    def set_current_tenant
      @tenant = current_tenant_user.tenant
    end

    def set_sales_maintain
      @sales_maintain = @tenant.sales_maintains.includes(:areas).find(params[:id])
    end

    def sales_maintain_params
      attrs = %i[name username email phone_number address]
      attrs += %i[password password_confirmation] if password_required?
      params.require(:sales_maintain).permit(*attrs, area_ids: [])
    end

    def password_required?
      @sales_maintain&.new_record? || params.dig(:sales_maintain, :password).present?
    end
  end
