# frozen_string_literal: true

class Crud::ShowComponent < ViewComponent::Base
  extend Dry::Initializer

  option :record
  option :showable_columns, optional: true
  option :column_labels, default: -> { {} }
  option :columns_config, default: -> { [] } # Array of ColumnConfig structs for formatting
  option :displayable_columns, optional: true
  option :show_header, default: -> { true }
  option :show_actions, default: -> { true }
  option :show_default_rows, default: -> { false }
  option :title, optional: true
  option :edit_path, optional: true
  option :delete_path, optional: true
  option :back_path, optional: true

  include CrudFormatHelper

  def initialize(**args)
    super
    @showable_columns = Array(showable_columns || displayable_columns || [])
  end

  def detail_fields
    @detail_fields ||= []
  end

  def detail_field(&block)
    return if block.nil?

    detail_fields << helpers.capture(&block)
    nil
  end

  def header_actions
    @header_actions ||= []
  end

  def with_header_action(label: nil, url:, icon: nil, style: :secondary, **options)
    header_actions << {
      label: label,
      url: url,
      icon: icon,
      style: style,
      options: options
    }
    nil
  end

  # Get column config for a specific column
  def column_config_for(column)
    Array(columns_config).find { |c| c.name.to_s == column.to_s }
  end

  # Resolves dot notation for associations (e.g., 'user.email')
  # Also handles formatting based on column config
  def resolve_column(rec, column)
    config = column_config_for(column)
    value = extract_column_value(rec, column)

    return display_nil_value if config&.boolean && value.nil?
    return format_value(value, config, rec) if config

    value.nil? ? display_nil_value : value
  end

  def extract_column_value(record, column)
    value = record
    column.to_s.split(".").each do |part|
      value = value.respond_to?(part) ? value.public_send(part) : nil
      break if value.nil?
    end
    value
  end

  def format_value(value, config, rec)
    return format_attachment(rec, config.name) if is_attachment?(rec, config.name)

    crud_format_value(value, config, rec)
  end

  def display_nil_value
    crud_display_nil_value
  end

  def render_header_action(action)
    return if action[:url].blank?

    options = action[:options] || {}
    data = (options[:data] || {}).dup
    data[:turbo_frame] ||= "main_content"
    if options[:method].present?
      data[:turbo_method] ||= options[:method]
      if options[:method].to_s == "delete"
        data[:turbo_confirm] ||= "Apakah Anda yakin ingin menghapus data ini?"
      end
    end
    classes = options[:class] || header_action_class(action[:style])
    link_options = options.except(:data, :class, :method)

    link_to(action[:url], { class: classes, data: data }.merge(link_options)) do
      icon_tag = header_action_icon(action[:icon])
      label = action[:label].to_s

      if label.present? && icon_tag.present?
        icon_tag + " #{label}"
      elsif label.present?
        label
      else
        icon_tag
      end
    end
  end

  def format_link(value, config, rec)
    crud_format_link(value, config, rec)
  end

  def display_boolean(value)
    crud_display_boolean(value)
  end

  def format_currency(value)
    crud_format_currency(value)
  end

  def format_date(value)
    crud_format_date(value)
  end

  def format_datetime(value)
    crud_format_datetime(value)
  end

  def format_enum(value, rec, column_name)
    crud_format_enum(value, rec, column_name)
  end

  def is_attachment?(rec, column_name)
    rec.respond_to?(column_name) && rec.public_send(column_name).respond_to?(:attached?)
  end

  def format_attachment(rec, column_name)
    attachment = rec.public_send(column_name)
    return display_nil_value unless attachment.attached?

    if attachment.is_a?(ActiveStorage::Attached::One)
      render_image_thumbnail(attachment.blob)
    else
      # Handle has_many_attached if needed
      display_nil_value
    end
  end

  def render_image_thumbnail(blob)
    image_path = Rails.application.routes.url_helpers.rails_blob_path(blob, only_path: true)
    content_tag(:div, class: "attachment-preview") do
      image_tag(image_path, class: "img-thumbnail", style: "max-width: 300px; max-height: 300px;")
    end
  end

  def header_action_class(style)
    return "btn btn-sm btn-outline-secondary" if style.blank?

    "btn btn-sm btn-#{style.to_s.tr("_", "-")}"
  end

  def header_action_icon(icon)
    return "" if icon.blank?

    classes = icon.to_s.strip
    classes = classes.include?(" ") ? classes : (classes.start_with?("fa-") ? "fas #{classes}" : "fas fa-#{classes}")

    content_tag(:i, "", class: classes)
  end
end
