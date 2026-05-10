# frozen_string_literal: true

# Tab - Plain Ruby Object (PORO)
# Represents a tab set with id and active tab
#
# Usage:
#   @tab = Tab.new(id: "tenants_show_tab", active: "detail")
class Tab
  extend Dry::Initializer

  option :id
  option :active, default: proc { nil }

  # Get the tab definition from registry
  def definition
    @definition ||= TabRegistry.load(id)
  end

  # Get all tabs with active state set
  def tabs_with_active_state
    return [] unless definition

    definition.map do |tab|
      tab.merge(active: tab[:id] == active)
    end
  end

  # Get paths for this tab set from TabPathRegistry
  def paths
    TabPathRegistry.load(id)
  end
end
