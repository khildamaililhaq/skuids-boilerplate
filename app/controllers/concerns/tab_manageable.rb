# frozen_string_literal: true

# TabManageable concern
# Provides helper method to build Tab instances in controllers
#
# Usage in controller:
#   include TabManageable
#
#   def show
#     @tab = build_tab("tenants_show_tab", active: "detail")
#   end
module TabManageable
  extend ActiveSupport::Concern

  # Build a Tab instance
  # @param tab_id [String] the tab set identifier
  # @param active [String] the active tab id within this set
  # @return [Tab] the Tab instance
  def build_tab(tab_id, active: nil)
    Tab.new(id: tab_id, active: active)
  end

  included do
    helper_method :build_tab if respond_to?(:helper_method)
  end
end
