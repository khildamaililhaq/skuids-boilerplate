# frozen_string_literal: true

module Crud::Configurable
    extend ActiveSupport::Concern

    included do
      helper_method :resource_config, :index_component_args, :show_component_args, :form_component_args, :build_tabs if respond_to?(:helper_method)

      # Auto-authorize CRUD actions if Pundit is available and enabled in config
      before_action :authorize_resource, if: -> { defined?(Pundit) && resource_config&.authorize? }
    end

    class_methods do
      # Define CRUD configuration at class level
      # @param model [Class] The ActiveRecord model class
      # @param name [String] Human-readable resource name (optional)
      def crud_config(model:, name: nil, &block)
        @crud_config = Crud::ResourceConfig.new(
          model_class: model,
          resource_name: name,
          &block
        )
      end

      # Walk up the ancestor chain so subclasses automatically inherit the
      # nearest parent's crud_config without needing to re-declare it.
      def crud_resource_config
        @crud_config || (superclass.respond_to?(:crud_resource_config) ? superclass.crud_resource_config : nil)
      end

      # Define parent resource for nested controllers
      def belongs_to_resource(name, class_name:)
        @parent_resource_name = name
        @parent_resource_class = class_name
      end

      def parent_resource_config
        { name: @parent_resource_name, class_name: @parent_resource_class }
      end
    end

    # Instance method to access config
    def resource_config
      self.class.crud_resource_config
    end

    # ========================================
    # Path Helper Methods - Override in controller
    # ========================================

    # Override these in your controller to customize paths
    def index_paths
      {
        base: url_for(action: :index),
        new: url_for(action: :new),
        show: ->(record) { url_for(action: :show, id: record) },
        edit: ->(record) { url_for(action: :edit, id: record) },
        delete: ->(record) { url_for(action: :show, id: record) }
      }
    end

    def show_paths(record)
      {
        edit: url_for(action: :edit, id: record),
        delete: url_for(action: :show, id: record),
        back: url_for(action: :index)
      }
    end

    def form_paths(record)
      {
        cancel: record.persisted? ? url_for(action: :show, id: record) : url_for(action: :index),
        submit: record.persisted? ? url_for(action: :show, id: record) : url_for(action: :index)
      }
    end

    # ========================================
    # Component Args Methods - Use in views
    # ========================================

    def index_component_args(**overrides)
      resource_config.index_args(
        records: @records || instance_variable_get("@#{resource_config.model_class.model_name.plural}"),
        q: @q,
        paths: index_paths,
        current_sort: params[:sort],
        current_direction: params[:direction],
        per_page: params[:per_page]&.to_i || 10,
        patch_path: build_patch_path_proc, # For inline edits: PATCH path to update record
        can_update_proc: can_update_proc_for_inline_edits, # Check if user can update each record
        **overrides
      )
    end

    # Build a proc for patch_path that safely calls resource_path if it exists.
    # For controllers with update action but no resource_path helper, use a
    # default member path fallback built from the current route context.
    def build_patch_path_proc
      return nil unless self.class.action_methods.include?("update")

      if respond_to?(:resource_path, true)
        ->(record) { resource_path(record) }
      else
        ->(record) { default_member_path_for(record) }
      end
    end

    def default_member_path_for(record)
      url_for(request.path_parameters.merge(action: :show, id: record.to_param, only_path: true))
    rescue StandardError
      nil
    end

    # Helper for inline editable switches: determines if current user can update a record
    # Returns a proc that receives a record and returns true/false
    def can_update_proc_for_inline_edits
      ->(record) do
        next true unless defined?(Pundit) && respond_to?(:policy)

        policy(record).update?
      rescue Pundit::NotAuthorizedError, Pundit::NotDefinedError
        false
      end
    end

    def show_component_args(record = nil, **overrides)
      record ||= @record || instance_variable_get("@#{resource_config.model_class.model_name.singular}")
      resource_config.show_args(
        record: record,
        paths: show_paths(record),
        **overrides
      )
    end

    def form_component_args(record = nil, **overrides)
      record ||= @record || instance_variable_get("@#{resource_config.model_class.model_name.singular}")
      resource_config.form_args(
        record: record,
        paths: form_paths(record),
        **overrides
      )
    end

    # ========================================
    # Tab Building - Auto-builds tabs from config
    # ========================================

    def build_tabs(current_tab: nil)
      return nil unless resource_config.has_tabs?

      record = instance_variable_get("@#{resource_config.model_class.model_name.singular}")
      current_tab ||= resource_config.tabs_config.first&.name

      Crud::TabManager.new(context: self, current_tab: current_tab) do |tabs|
        resource_config.tabs_config.each do |tab_config|
          case tab_config.type
          when :show
            tabs.tab tab_config.name,
                     title: tab_config.title,
                     path: url_for(action: :show, id: record),
                     component: Crud::ShowComponent,
                     args: show_component_args(record)
          when :nested_index
            nested_data = send("#{tab_config.name}_tab_data")
            tabs.tab tab_config.name,
                     title: tab_config.title,
                     path: nested_data[:path],
                     component: Crud::IndexComponent,
                     args: nested_data[:args]
          end
        end
      end.build
    end

    # ========================================
    # Authorization - Auto Pundit integration
    # ========================================

    private

    def authorize_resource
      record = case action_name
      when "index"
                 authorize resource_config.model_class
      when "new", "create"
                 authorize resource_config.model_class.new
      when "show", "edit", "update", "destroy"
                 record = instance_variable_get("@#{resource_config.model_class.model_name.singular}")
                 authorize record if record
      end
    end

    def policy_scope_for_index
      if defined?(Pundit)
        policy_scope(resource_config.model_class)
      else
        resource_config.model_class.all
      end
    end
end
