# frozen_string_literal: true

# TabsComponent renders tab navigation only
# Content rendering is handled by the controller/view
#
# Usage in view:
#   @tab = Tab.new(id: "tenants_show_tab", active: "detail")
#   <%= render TabsComponent.new(tab: @tab, resource: @tenant) %>
class TabsComponent < ViewComponent::Base
  extend Dry::Initializer

  option :tab
  option :resource, default: proc { nil }

  def render?
    tab.definition.any?
  end

  def tabs_with_paths
    tab.tabs_with_active_state.map do |tab_item|
      path_lambda = tab.paths[tab_item[:id].to_sym]
      path = path_lambda ? path_lambda.call(resource) : "#"
      tab_item.merge(path: path)
    end
  end
end
