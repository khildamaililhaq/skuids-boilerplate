# frozen_string_literal: true

module Crud
  # Tab Manager for declarative tab configuration
  # Replaces deprecated tab gems with a clean DSL
  class TabManager
    extend Dry::Initializer

    option :context
    option :current_tab

    attr_reader :tabs

    def initialize(**options)
      super
      @tabs = []
      yield(self) if block_given?
    end

    # DSL to add a tab
    def tab(key, title:, path:, component: nil, partial: nil, **options)
      @tabs << {
        key: key,
        tab_title: title,
        tab_path: path,
        active: current_tab == key,
        object: component || partial,
        object_args: options[:args] || {},
        render_type: component ? :component : :partial
      }
    end

    # Build tabs for rendering
    def build
      Crud::TabBuilderService.call(tabs_config: @tabs)
    end

    # Convenience method to render tabs directly
    def render
      Crud::TabsComponent.new(tabs: build)
    end
  end
end
