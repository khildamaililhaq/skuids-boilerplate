# frozen_string_literal: true

class Crud::ResourceConfig
    extend Dry::Initializer

    option :model_class
    option :resource_name, optional: true

    attr_reader :columns_config, :filters_config, :form_fields_config, :tabs_config, :authorize_actions, :actions_config

    def initialize(**options)
      super
      @resource_name = resource_name || model_class.model_name.human
      @columns_config = []
      @filters_config = []
      @form_fields_config = []
      @tabs_config = []
      @actions_config = []
      @authorize_actions = true # Enable authorization by default

      yield(self) if block_given?
    end

    # ========================================
    # DSL Methods
    # ========================================

    # Define a displayable column with options
    # @param name [Symbol] Column name
    # @param label [String] Display label (default: humanized name)
    # @param sortable [Boolean] Whether column is sortable
    # @param searchable [Boolean] Whether column is searchable (uses _cont predicate)
    # @param enumerable [Boolean] Use enum values from model
    # @param boolean [Boolean] Display as Yes/No badge
    # @param currency [Boolean] Format as currency (IDR)
    # @param date [Boolean] Format as date
    # @param datetime [Boolean] Format as datetime
    # @param link [Boolean] Format as link (using value as URL)
    # @param link_target [String] Target for link (_blank, etc)
    # @param display_on [Symbol] Where to display - :index, :show, or nil for both (default: nil)
    # @param inline_editable [Boolean] For boolean columns: render as inline switch (default: true for booleans, false otherwise)
    def column(name, label: nil, sortable: false, searchable: false,
               enumerable: false, boolean: nil, currency: nil,
               date: false, datetime: false, link: false, link_target: nil, display_on: nil, inline_editable: nil, format: nil, **extra_options)
      format ||= extra_options.delete(:format)
      resolved_boolean = boolean.nil? ? infer_boolean_column?(name) : boolean
      resolved_currency = currency
      resolved_date = date
      resolved_datetime = datetime

      case format
      when :currency
        resolved_currency = true
      when :date
        resolved_date = true
      when :datetime
        resolved_datetime = true
      when :boolean
        resolved_boolean = true
      when nil
        # no-op
      else
        extra_options[:format] = format
      end

      resolved_currency = infer_currency_column?(name, label) if resolved_currency.nil?
      resolved_currency = false if resolved_currency.nil?

      # Default: inline_editable is true for boolean columns, false otherwise
      inline_editable = resolved_boolean if inline_editable.nil?

      @columns_config << ColumnConfig.new(
        name: name,
        label: label || name.to_s.humanize,
        sortable: sortable,
        searchable: searchable,
        enumerable: enumerable,
        boolean: resolved_boolean,
        currency: resolved_currency,
        date: resolved_date,
        datetime: resolved_datetime,
        link: link,
        link_target: link_target,
        display_on: display_on,
        inline_editable: inline_editable,
        options: extra_options
      )
      self
    end

    # Define a filter
    # @param name [Symbol] Filter name (Ransack predicate will be auto-added)
    # @param label [String] Display label
    # @param type [Symbol] Filter type (:select, :date_range, :number_range, :price_range, :text)
    # @param options [Array] Options for select type
    def filter(name, label: nil, type: :select, options: nil, **extra)
      @filters_config << FilterConfig.new(
        name: name,
        label: label || name.to_s.humanize,
        type: type,
        options: options,
        extra: extra
      )
      self
    end

    # Define a form field
    # @param name [Symbol] Field name
    # @param type [Symbol] Field type (:string, :text, :email, :phone, :number, :select, :boolean, :date, :datetime, :currency)
    # @param label [String] Display label
    # @param use_only [Symbol] :new, :edit, or nil for both
    def form_field(name, type:, label: nil, use_only: nil, **field_options)
      @form_fields_config << FormFieldConfig.new(
        name: name,
        type: type,
        label: label || name.to_s.humanize,
        use_only: use_only,
        options: field_options
      )
      self
    end

    # Define a tab for show page
    # @param name [Symbol] Tab identifier
    # @param title [String] Tab display title
    # @param type [Symbol] Tab type - :show (details), :nested_index (list), :nested_form, :custom
    # @param nested_controller [String] Controller class name for nested resources
    def tab(name, title:, type: :show, nested_controller: nil)
      @tabs_config << TabConfig.new(
        name: name,
        title: title,
        type: type,
        nested_controller: nested_controller
      )
      self
    end

    # Check if tabs are configured
    def has_tabs?
      @tabs_config.any?
    end

    # Configure authorization
    # @param enabled [Boolean] Enable or disable authorization for this resource
    def authorize(enabled: true)
      @authorize_actions = enabled
      self
    end

    # Check if authorization is enabled
    def authorize?
      @authorize_actions
    end

    # Define actions
    def actions(&block)
      builder = ActionBuilder.new
      yield(builder)
      @actions_config = builder.actions
      self
    end

    # Check if actions are configured
    def has_actions?
      @actions_config.present?
    end

    # ========================================
    # Computed Properties
    # ========================================

    def columns
      @columns_config.map(&:name)
    end

    # Get columns for index view (display_on: :index or nil)
    def index_columns
      @columns_config.select { |col| col.display_on.nil? || col.display_on == :index }.map(&:name)
    end

    # Get columns for show view (display_on: :show or nil)
    def show_columns
      @columns_config.select { |col| col.display_on.nil? || col.display_on == :show }.map(&:name)
    end

    def column_labels
      labels = @columns_config.each_with_object({}) do |col, hash|
        hash[col.name] = col.label
      end
      labels.merge(searchable_labels).merge(filter_labels)
    end

    def sortable_columns
      @columns_config.select(&:sortable).map(&:name)
    end

    def searchable_columns
      @columns_config.select(&:searchable).map { |col| :"#{col.name}_cont" }
    end

    def searchable_labels
      @columns_config.select(&:searchable).each_with_object({}) do |col, hash|
        hash[:"#{col.name}_cont"] = col.label
      end
    end

    def filterable_columns
      @filters_config.map do |f|
        case f.type
        when :date_range
          { f.name => :date_range }
        when :number_range
          { f.name => :number_range }
        when :price_range
          { f.name => :price_range }
        when :searchable_select
          { f.name => :searchable_select }
        else
          ransack_predicate_for(f)
        end
      end
    end

    def filter_options
      @filters_config.each_with_object({}) do |f, hash|
        if f.type == :searchable_select
          hash[f.name] = {
            route: f.extra[:route],
            placeholder: f.extra[:placeholder],
            display_field: f.extra[:display_field] || :name,
            value_field: f.extra[:value_field] || :id
          }
        else
          key = ransack_predicate_for(f)
          hash[key] = f.options if f.options && key.is_a?(Symbol)
        end
      end
    end

    def filter_labels
      @filters_config.each_with_object({}) do |f, hash|
        key = ransack_predicate_for(f)
        hash[key] = f.label if key.is_a?(Symbol)
        hash[f.name] = f.label # For date_range etc
      end
    end

    def form_fields(action = nil)
      fields = @form_fields_config
      fields = fields.select { |f| f.use_only.nil? || f.use_only == action } if action
      fields.each_with_object({}) do |f, hash|
        hash[f.name] = f.to_component_hash
      end
    end

    # Get column config by name
    def column_config_for(name)
      @columns_config.find { |c| c.name == name }
    end

    # ========================================
    # Component Args Generators
    # ========================================

    def index_args(records:, q:, paths:, current_sort: nil, current_direction: nil, per_page: 10, **overrides)
      {
        records: records,
        q: q,
        title: resource_name.pluralize,
        displayable_columns: index_columns,
        column_labels: column_labels,
        columns_config: @columns_config.select { |col| col.display_on.nil? || col.display_on == :index },
        filterable_columns: filterable_columns,
        filter_options: filter_options,
        searchable_columns: searchable_columns,
        sortable_columns: sortable_columns,
        actions_config: @actions_config,
        base_path: paths[:base],
        new_path: paths[:new],
        show_path: paths[:show],
        edit_path: paths[:edit],
        delete_path: paths[:delete],
        current_sort: current_sort,
        current_direction: current_direction,
        per_page: per_page
      }.merge(overrides)
    end

    # Alias for backward compatibility
    alias index_component_args index_args

    def show_args(record:, paths:, **overrides)
      {
        record: record,
        showable_columns: show_columns,
        column_labels: column_labels,
        columns_config: @columns_config.select { |col| col.display_on.nil? || col.display_on == :show },
        edit_path: paths[:edit],
        delete_path: paths[:delete],
        back_path: paths[:back]
      }.merge(overrides)
    end

    def form_args(record:, paths:, submit_label: nil, **overrides)
      action = record.persisted? ? :edit : :new
      {
        record: record,
        fillable_columns: form_fields(action),
        submit_label: submit_label || (record.persisted? ? "Perbarui #{resource_name}" : "Tambah #{resource_name}"),
        cancel_url: paths[:cancel],
        form_url: paths[:submit]
      }.merge(overrides)
    end

    def nested_index_args(records:, q:, parent:, paths:, current_sort: nil, current_direction: nil, per_page: 10, **overrides)
      {
        parent: parent,
        records: records,
        q: q,
        resource_name: model_class.model_name.singular.to_sym,
        displayable_columns: index_columns,
        column_labels: column_labels,
        columns_config: @columns_config.select { |col| col.display_on.nil? || col.display_on == :index },
        filterable_columns: filterable_columns,
        filter_options: filter_options,
        searchable_columns: searchable_columns,
        sortable_columns: sortable_columns,
        actions_config: @actions_config,
        base_path: paths[:base],
        new_path: paths[:new],
        show_path: paths[:show],
        edit_path: paths[:edit],
        delete_path: paths[:delete],
        current_sort: current_sort,
        current_direction: current_direction,
        per_page: per_page
      }.merge(overrides)
    end

    private

    def infer_boolean_column?(name)
      return false if name.to_s.include?(".")

      model_class.columns_hash[name.to_s]&.type == :boolean
    rescue StandardError
      false
    end

    def infer_currency_column?(name, label)
      field = name.to_s.split(".").last
      return false if field.blank?
      return false if field.match?(/(quantity|qty|stock|count|jumlah)/)

      field_match = field.match?(/(price|amount|balance|nominal|cost|fee|charge|tarif|nilai|biaya|harga)/)
      label_match = label.to_s.downcase.match?(/(harga|biaya|nominal|saldo|tarif|fee|amount|price)/)

      field_match || label_match
    end

    def ransack_predicate_for(filter_config)
      case filter_config.type
      when :select
        :"#{filter_config.name}_eq"
      when :text
        :"#{filter_config.name}_cont"
      when :date_range, :number_range, :price_range
        filter_config.name # Return raw name, handled specially
      else
        :"#{filter_config.name}_eq"
      end
    end
end

  # ========================================
  # Config Value Objects
  # ========================================

  ColumnConfig = Struct.new(
    :name, :label, :sortable, :searchable, :enumerable,
    :boolean, :currency, :date, :datetime, :link, :link_target, :display_on, :inline_editable, :options,
    keyword_init: true
  )

  FilterConfig = Struct.new(:name, :label, :type, :options, :extra, keyword_init: true) do
    def ransack_predicate
      case type
      when :select then :"#{name}_eq"
      when :text then :"#{name}_cont"
      else name
      end
    end

    def range_filter?
      %i[date_range number_range price_range].include?(type)
    end
  end

  FormFieldConfig = Struct.new(:name, :type, :label, :use_only, :options, keyword_init: true) do
    def to_component_hash
      base = { type: type, label: label }
      base.merge(options || {})
    end
  end

  ActionConfig = Struct.new(:name, :label, :icon, :url, :if_condition, :options, keyword_init: true)

  class ActionBuilder
    attr_reader :actions

    def initialize
      @actions = []
    end

    def view(label: nil, icon: "eye", **options)
      @actions << ActionConfig.new(name: :view, label: label, icon: icon, options: options)
    end

    def edit(label: nil, icon: "edit", **options)
      @actions << ActionConfig.new(name: :edit, label: label, icon: icon, options: options)
    end

    def delete(label: nil, icon: "trash-alt", **options)
      @actions << ActionConfig.new(name: :delete, label: label, icon: icon, options: options)
    end

    def custom(name, label:, url:, icon: nil, **options)
      @actions << ActionConfig.new(name: name, label: label, url: url, icon: icon, options: options)
    end
  end
