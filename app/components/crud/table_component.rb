class Crud::TableComponent < ViewComponent::Base
  include CrudHelper
  include CrudFormatHelper

  attr_reader :records, :columns, :column_labels, :sortable_columns, :show_path, :edit_path, :delete_path, :actions, :can_update_proc, :can_delete_proc, :actions_config, :columns_config, :q, :patch_path, :current_sort, :current_direction, :base_path, :per_page

  def initialize(records:, columns:, q: nil, patch_path: nil, current_sort: nil, current_direction: nil, base_path: nil, per_page: 10, column_labels: {}, sortable_columns: [], show_path: nil, edit_path: nil, delete_path: nil, actions: [], can_update_proc: nil, can_delete_proc: nil, actions_config: [], columns_config: [])
    @records = records
    @columns = columns
    @column_labels = column_labels
    @sortable_columns = sortable_columns
    @show_path = show_path
    @edit_path = edit_path
    @delete_path = delete_path
    @actions = actions
    @can_update_proc = can_update_proc
    @can_delete_proc = can_delete_proc
    @actions_config = actions_config
    @columns_config = columns_config
    @q = q
    @patch_path = patch_path
    @current_sort = current_sort
    @current_direction = current_direction
    @base_path = base_path
    @per_page = per_page
  end

  def displayable_columns
    columns.is_a?(Hash) ? columns.keys : Array(columns)
  end

  def card_title_column
    # Use the first column as the title for the mobile card view by default
    displayable_columns.first
  end

  def card_body_columns
    displayable_columns.reject { |c| c == card_title_column }
  end

  def has_actions?
    show_path.present? || edit_path.present? || delete_path.present? || Array(actions_config).any? || Array(actions).any?
  end

  def sortable?(column)
    sortable_columns.include?(column)
  end

  def sort_icon(column)
    return "" unless sortable?(column)
    return "&harr;" unless current_sort.to_s == column.to_s

    current_direction == "asc" ? "&uarr;" : "&darr;"
  end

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

  def per_page_value
    return per_page unless defined?(view_context)

    view_context.params[:per_page]&.to_i || per_page
  end

  def inline_editable_column?(column)
    config = column_config_for(column)
    return false unless config
    return false unless config.boolean

    config.inline_editable
  end

  def can_update_record?(record)
    return true unless can_update_proc.respond_to?(:call)

    can_update_proc.call(record)
  end

  def get_patch_path(record)
    return nil if patch_path.nil?

    patch_path.respond_to?(:call) ? patch_path.call(record) : patch_path
  end

  def column_config_for(column)
    Array(columns_config).find { |config| config.name.to_s == column.to_s }
  end

  def resolve_column(record, column)
    config = column_config_for(column)
    value = extract_column_value(record, column)
    return format_value(value, config, record) if config

    value.nil? ? crud_display_nil_value : value
  end

  def render_action(action, record, mobile: false)
    return if action.nil?
    return if action.respond_to?(:if_condition) && action.if_condition.respond_to?(:call) && !action.if_condition.call(record)

    url = action_url_for(action, record)
    return if url.blank?

    label = action.label
    icon = action.icon
    options = action.options || {}
    data = (options[:data] || {}).dup
    classes = options[:class] || default_action_class(action.name, mobile: mobile)
    link_options = options.except(:data, :class, :method)

    if action.name == :delete
      data[:turbo_method] ||= :delete
      data[:turbo_confirm] ||= "Apakah Anda yakin?"
    else
      data[:turbo_frame] ||= "main_content" if %i[view edit].include?(action.name)
    end
    data[:turbo_method] ||= options[:method] if options[:method].present?

    link_to(url, { class: classes, data: data }.merge(link_options)) do
      if icon.present?
        icon_tag = content_tag(:i, "", class: "fas fa-#{icon}")
        label.present? ? icon_tag + " #{label}" : icon_tag
      else
        label.to_s
      end
    end
  end

  private

  def extract_column_value(record, column)
    value = record
    column.to_s.split(".").each do |part|
      value = value.respond_to?(part) ? value.public_send(part) : nil
      break if value.nil?
    end
    value
  end

  def format_value(value, config, record)
    return format_attachment(record, config.name) if attachment_column?(record, config.name)

    crud_format_value(value, config, record)
  end

  def attachment_column?(record, column_name)
    record.respond_to?(column_name) && record.public_send(column_name).respond_to?(:attached?)
  end

  def format_attachment(record, column_name)
    attachment = record.public_send(column_name)
    return crud_display_nil_value unless attachment.attached?

    if attachment.is_a?(ActiveStorage::Attached::One)
      render_image_thumbnail(attachment.blob)
    else
      crud_display_nil_value
    end
  end

  def render_image_thumbnail(blob)
    image_path = Rails.application.routes.url_helpers.rails_blob_path(blob, only_path: true)
    content_tag(:div, class: "attachment-preview") do
      image_tag(image_path, class: "img-thumbnail", style: "max-width: 300px; max-height: 300px;")
    end
  end

  def action_url_for(action, record)
    case action.name
    when :view
      show_path&.call(record)
    when :edit
      edit_path&.call(record)
    when :delete
      delete_path&.call(record)
    else
      action.url.respond_to?(:call) ? action.url.call(record) : action.url
    end
  end

  def default_action_class(action_name, mobile: false)
    base = mobile ? "btn btn-sm" : "btn btn-sm btn-outline-secondary"
    case action_name
    when :edit
      mobile ? "btn btn-sm btn-primary" : "btn btn-sm btn-outline-primary"
    when :delete
      mobile ? "btn btn-sm btn-danger" : "btn btn-sm btn-outline-danger"
    when :view
      mobile ? "btn btn-sm btn-light" : "btn btn-sm btn-outline-secondary"
    else
      base
    end
  end
end
