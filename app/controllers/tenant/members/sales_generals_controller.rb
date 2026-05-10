# frozen_string_literal: true

  class Tenant::Members::SalesGeneralsController < Tenant::BaseController
    include Crud::Configurable
    include TabManageable

    before_action :authenticate_tenant_user!
    before_action :set_current_tenant
    before_action :set_sales_general, only: %i[show edit update destroy]

    # ========================================
    # Configuration
    # ========================================
    crud_config model: SalesGeneral do |c|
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

    # ========================================
    # Actions
    # ========================================

    def index
      @q = @tenant.sales_generals.ransack(params[:q])
      @sales_generals = Crud::QueryBuilderService.call(scope: @q.result, params: params)
      @tab = build_tab("tenant_members_tab", active: "sales_general")
    end

    def autocomplete
      @q = @tenant.sales_generals.ransack(email_cont: params[:term])
      @users = @q.result.limit(20).select(:id, :email, :name)
      render json: @users.map { |u| { id: u.id, name: u.email || u.name } }
    end

    def show
      @tab = build_tab("tenant_members_tab", active: "sales_general")
    end

    def new
      @sales_general = @tenant.sales_generals.build
      @tab = build_tab("tenant_members_tab", active: "sales_general")
    end

    def create
      @sales_general = @tenant.sales_generals.build(sales_general_params)
      if @sales_general.save
        redirect_to tenant_members_sales_generals_path, notice: "Sales General berhasil dibuat."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_general")
        load_query
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @tab = build_tab("tenant_members_tab", active: "sales_general")
    end

    def update
      if @sales_general.update(sales_general_params)
        redirect_to tenant_members_sales_generals_path, notice: "Sales General berhasil diperbarui."
      else
        @tab = build_tab("tenant_members_tab", active: "sales_general")
        load_query
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @sales_general.destroy
        redirect_to tenant_members_sales_generals_path, notice: "Sales General berhasil dihapus."
      else
        redirect_to tenant_members_sales_generals_path, alert: "Tidak dapat menghapus Sales General."
      end
    end

    private

    def load_query
      @q = @tenant.sales_generals.ransack(params[:q])
      @sales_generals = Crud::QueryBuilderService.call(scope: @q.result, params: params)
    end

    def set_current_tenant
      @tenant = current_tenant_user.tenant
    end

    def set_sales_general
      @sales_general = @tenant.sales_generals.find(params[:id])
    end

    def sales_general_params
      attrs = %i[name username email phone_number address]
      attrs += %i[password password_confirmation] if password_required?
      params.require(:sales_general).permit(*attrs)
    end

    def password_required?
      @sales_general&.new_record? || params.dig(:sales_general, :password).present?
    end
  end
