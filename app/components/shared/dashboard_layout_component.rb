# frozen_string_literal: true

class Shared::DashboardLayoutComponent < ViewComponent::Base
  include Rails.application.routes.url_helpers
  include ActionView::Helpers::FormHelper

  def initialize(title: "Dashboard", menu: [], current_user: nil, context: :core)
    @title = title
    @menu = menu
    @current_user = current_user
    @context = context
  end
end
