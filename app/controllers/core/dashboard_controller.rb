# frozen_string_literal: true

class Core::DashboardController < Core::BaseController
  include TabManageable

  def index
    @tab = build_tab("core_dashboard_tab", active: "overview")
  end
end
