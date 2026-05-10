# frozen_string_literal: true

class Tenant::DashboardController < Tenant::BaseController
  include TabManageable

  layout "application"

  before_action :set_tenant

  def index
    @tab = build_tab("tenant_dashboard_tab", active: "overview")
  end

  private

  def set_tenant
    @tenant = current_tenant_user.tenant
  end
end
