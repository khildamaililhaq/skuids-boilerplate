# frozen_string_literal: true

# TabRegistry loads tab structure definitions from app/tabs/definitions/
# Each definition file contains an array of tab hashes with id, title, icon
#
# File: app/tabs/definitions/tenants_show_tab.rb
# Returns:
#   [
#     { id: "detail", title: "Detail", icon: "fa-home" },
#     { id: "area", title: "Area", icon: "fa-map" },
#     { id: "user", title: "User", icon: "fa-users" }
#   ]
class TabRegistry
  DEFINITIONS_PATH = Rails.root.join("app/tabs/definitions")

  # Load a tab definition by id
  # @param tab_id [String] the tab definition identifier
  # @return [Array<Hash>] array of tab hashes
  def self.load(tab_id)
    @registry ||= {}

    unless @registry.key?(tab_id)
      file_path = DEFINITIONS_PATH.join("#{tab_id}.rb")

      if file_path.exist?
        @registry[tab_id] = instance_eval(File.read(file_path))
      else
        Rails.logger.warn("Tab definition not found: #{file_path}")
        return []
      end
    end

    @registry[tab_id]
  end

  # Reset the registry cache (useful for testing/development)
  def self.reset
    @registry = {}
  end
end
