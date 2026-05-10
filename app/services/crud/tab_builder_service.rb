# frozen_string_literal: true

class Crud::TabBuilderService < ApplicationService
    option :tabs_config

    def call
      tabs_config.map { |config| build_tab(config) }
    end

    private

    def build_tab(config)
      {
        tab_title: config[:tab_title] || config[:title],
        tab_path: config[:tab_path] || config[:path],
        active: config[:active],
        object: config[:object] || config[:component],
        object_args: config[:object_args] || config[:component_args] || {}
      }
    end
end
