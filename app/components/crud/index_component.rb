# frozen_string_literal: true

class Crud::IndexComponent < ViewComponent::Base
  extend Dry::Initializer

  # Required parameters
  option :records
  option :displayable_columns

  # Optional parameters with defaults
  option :column_labels, default: -> { {} }
  option :columns_config, default: -> { [] } # Array of ColumnConfig structs for formatting
  option :filterable_columns, default: -> { [] }
  option :filter_options, default: -> { {} }
  option :searchable_columns, default: -> { [] }
  option :sortable_columns, default: -> { [] }
  option :actions_config, default: -> { [] }
  option :per_page, default: -> { 10 }
  option :show_header, default: -> { true }
  option :show_new_button, default: -> { true }
  option :new_button_label, default: -> { "Tambah Data" }
  option :title, default: -> { "Data" }
  option :new_path, optional: true
  option :show_path, optional: true
  option :edit_path, optional: true
  option :delete_path, optional: true
  option :patch_path, optional: true
  option :can_update_proc, optional: true
  option :base_path, optional: true
  option :current_sort, optional: true
  option :current_direction, optional: true
  option :q, optional: true

  include CrudHelper

  def filter_component_args
    {
      q: @q,
      filters: filterable_columns,
      options: filter_options,
      search_fields: searchable_columns,
      base_path: base_path
    }
  end

  def table_component_args
    {
      records: records,
      columns: displayable_columns,
      column_labels: column_labels,
      show_path: show_path,
      edit_path: edit_path,
      delete_path: delete_path,
      sortable_columns: sortable_columns,
      current_sort: current_sort,
      current_direction: current_direction,
      base_path: base_path,
      actions_config: actions_config,
      columns_config: columns_config,
      patch_path: patch_path,
      can_update_proc: can_update_proc
    }
  end

  # Check if we have any search fields
  def has_search?
    searchable_columns.any?
  end

  # Check if we have any filter fields
  def has_filters?
    filterable_columns.any?
  end

  # Check if a column is sortable
  def sortable?(column)
    sortable_columns.include?(column)
  end

  # Get the sort direction for the next click (toggle between asc/desc)
  def next_sort_direction(column)
    if current_sort.to_s == column.to_s
      current_direction == "asc" ? "desc" : "asc"
    else
      "asc"
    end
  end

  # Get sort icon for a column
  def sort_icon(column)
    return "" unless sortable?(column)
    return "⇅" unless current_sort.to_s == column.to_s

    current_direction == "asc" ? "↑" : "↓"
  end

  # Build sort URL with preserved params
  def sort_url(column)
    return "#" unless sortable?(column)

    params_q = defined?(view_context) ? view_context.params[:q] : nil
    extra_params = if defined?(view_context)
                     view_context.params.to_unsafe_h.except("q", "sort", "direction", "page", "controller", "action", "utf8", "commit")
    else
                     {}
    end
    url_params = build_sort_params(column, current_sort, current_direction, per_page_value, params_q: params_q, extra_params: extra_params)
    "#{base_path || request.path}?#{url_params.to_query}"
  end

  # Get the current per_page value from params or default
  def per_page_value
    return per_page unless defined?(view_context)

    view_context.params[:per_page]&.to_i || per_page
  end

  # Format filter value for display in active filters badge
  def format_filter_value(value)
    case value
    when TrueClass, FalseClass
      value ? "Ya" : "Tidak"
    when Date
      LocalizedDatetimeFormatter.date(value)
    when Time, DateTime
      LocalizedDatetimeFormatter.datetime(value)
    else
      value.to_s
    end
  end
end
