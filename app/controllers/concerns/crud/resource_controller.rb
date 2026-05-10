# frozen_string_literal: true

module Crud
  # Controller concern for CRUD operations
  # Reduces boilerplate in controllers following DRY principle
  module ResourceController
    extend ActiveSupport::Concern

    included do
      class_attribute :resource_config
      helper_method :resource_config if respond_to?(:helper_method)
    end

    class_methods do
      # DSL to configure resource in controller
      def configure_resource(model_class, &block)
        self.resource_config = Crud::ResourceConfig.new(model_class: model_class, &block)
      end
    end

    # Standard CRUD actions with service objects
    def index
      @q = collection_scope.ransack(params[:q])
      @records = query_service.call(scope: @q.result, params: params)

      # For convenience, set instance variable with resource name
      instance_variable_set("@#{resource_name.pluralize}", @records)

      # Auto-render if no view exists
      render_crud_component(:index) unless performed?
    end

    def show
      set_resource
      render_crud_component(:show) unless performed?
    end

    def new
      @record = collection_scope.build
      instance_variable_set("@#{resource_name}", @record)
      render_crud_component(:new) unless performed?
    end

    def create
      @record = collection_scope.build(resource_params)
      instance_variable_set("@#{resource_name}", @record)

      if @record.save
        redirect_to resources_path, notice: "#{resource_config.name} berhasil dibuat.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      set_resource
      render_crud_component(:edit) unless performed?
    end

    def update
      set_resource

      if @record.update(resource_params)
        respond_update_success(
          record: @record,
          permitted_params: resource_params,
          success_message: "#{resource_config.name} berhasil diperbarui.",
          html_redirect_path: resources_path
        ) do |format|
          format.turbo_stream do
            # For inline edits: respond with a turbo-stream that replaces the updated cell
            # The client receives the updated boolean value as an inline_switch component
            render_inline_switch_response(@record)
          end
        end
      else
        respond_update_failure(
          record: @record,
          error_message: "Gagal memperbarui #{resource_config.name.downcase}."
        ) do |format|
          format.turbo_stream do
            render turbo_stream: [
              turbo_stream.replace(
                "turbo-frame-errors",
                partial: "turbo_validation_errors",
                locals: { errors: @record.errors }
              ),
              turbo_stream_snackbar(
                type: :danger,
                message: "Gagal memperbarui #{resource_config.name.downcase}."
              )
            ], status: :unprocessable_entity
          end
        end
      end
    end

    private

    # Helper to render inline switch response for Turbo Stream
    def render_inline_switch_response(record)
      # Get the attribute being updated (from the request)
      # This renders back the inline_switch_component wrapped in turbo_stream
      attribute_name = resource_params.keys.first&.to_sym
      return head :ok unless attribute_name && resource_config.model_class.respond_to?(attribute_name)

      value = record.public_send(attribute_name)
      success_message = "#{resource_config.name} berhasil diperbarui."

      # Build the response - render the inline_switch component in a turbo-stream replace
      turbo_stream_content = [
        turbo_stream.replace(
          "cell-#{record.id}-#{attribute_name}",
          partial: "shared/inline_update_response",
          locals: {
            record: record,
            attribute_name: attribute_name,
            value: value,
            patch_path: resource_path(record),
            can_update: true  # Already authorized if we got here
          }
        ),
        turbo_stream_snackbar(type: :success, message: success_message)
      ]

      render turbo_stream: turbo_stream_content
    end

    def destroy
      set_resource

      if @record.destroy
        redirect_to resources_path, notice: "#{resource_config.name} berhasil dihapus.", status: :see_other
      else
        redirect_back fallback_location: resource_path(@record),
                      alert: "Gagal menghapus #{resource_config.name.downcase}."
      end
    end

    private

    def resource_name
      resource_config.model_class.model_name.param_key
    end

    def collection_scope
      resource_config.model_class.all
    end

    def set_resource
      @record = collection_scope.find(params[:id])
      instance_variable_set("@#{resource_name}", @record)
    end

    def query_service
      Crud::QueryBuilderService
    end

    # Override these in your controller
    def resource_params
      raise NotImplementedError, "#{self.class} must implement #resource_params"
    end

    def resource_path(record)
      raise NotImplementedError, "#{self.class} must implement #resource_path"
    end

    def resources_path
      raise NotImplementedError, "#{self.class} must implement #resources_path"
    end

    # Auto-render CRUD components without needing view files
    def render_crud_component(action)
      return if lookup_context.exists?(action, _prefixes, partial: false)

      case action
      when :index
        render inline: render_to_string(
          Crud::IndexComponent.new(
            **index_component_args
          )
        ), layout: true
      when :show
        render inline: render_to_string(
          Crud::ShowComponent.new(
            **show_component_args
          )
        ), layout: true
      when :new, :edit
        render inline: render_to_string(
          Crud::FormComponent.new(
            **form_component_args(action)
          )
        ), layout: true
      end
    end

    def index_component_args
      resource_config.index_component_args(
        records: @records,
        q: @q,
        paths: component_paths,
        current_sort: params[:sort],
        current_direction: params[:direction]
      )
    end

    def show_component_args
      resource_config.show_component_args(
        record: @record,
        paths: {
          edit: edit_resource_path(@record),
          delete: resource_path(@record),
          back: resources_path
        }
      )
    end

    def form_component_args(action)
      {
        record: @record,
        fillable_columns: fillable_columns,
        submit_label: action == :new ? "Tambah #{resource_config.name}" : "Perbarui #{resource_config.name}",
        cancel_url: @record.persisted? ? resource_path(@record) : resources_path,
        form_url: @record.persisted? ? resource_path(@record) : resources_path
      }
    end

    def component_paths
      {
        base: resources_path,
        new: new_resource_path,
        show: ->(record) { resource_path(record) },
        edit: ->(record) { edit_resource_path(record) },
        delete: ->(record) { resource_path(record) }
      }
    end

    # Override in controller to customize form fields
    def fillable_columns
      {}
    end

    def new_resource_path
      url_for(action: :new)
    end

    def edit_resource_path(record)
      url_for(action: :edit, id: record)
    end
  end
end
