# frozen_string_literal: true

# TabPathRegistry manages path resolution for tabs
# Each tab set has its own path definition file that knows how to build URLs
#
# File: app/tabs/paths/tenants_show_paths.rb
# Returns a hash of lambdas:
#   {
#     detail: ->(resource) { Rails.application.routes.url_helpers.core_tenant_path(resource) },
#     area: ->(resource) { Rails.application.routes.url_helpers.core_tenant_areas_path(resource) }
#   }
#
# Usage in view:
#   <% tab.tabs_with_active_state.each do |tab_item| %>
#     <%= link_to tab_item[:title], tab.paths[tab_item[:id]].call(@tenant) %>
#   <% end %>
class TabPathRegistry
  PATHS_PATH = Rails.root.join("app/tabs/paths")

  # Load path definitions for a tab set
  # @param tab_id [String] the tab identifier (e.g., "tenants_show_tab")
  # @return [Hash] hash with tab ids as keys and path lambdas as values
  def self.load(tab_id)
    @registry ||= {}

    unless @registry.key?(tab_id)
      file_path = PATHS_PATH.join("#{tab_id}.rb")

      if file_path.exist?
        @registry[tab_id] = instance_eval(File.read(file_path))
      else
        Rails.logger.warn("Tab paths not found: #{file_path}")
        return {}
      end
    end

    @registry[tab_id]
  end

  # Reset the registry cache
  def self.reset
    @registry = {}
  end
end
