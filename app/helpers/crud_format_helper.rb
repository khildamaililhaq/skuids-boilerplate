# frozen_string_literal: true

module CrudFormatHelper
  def crud_format_value(value, config, record)
    return crud_display_nil_value if value.nil? && !config.boolean

    if config.link
      crud_format_link(value, config, record)
    elsif config.boolean
      crud_display_boolean(value)
    elsif config.currency
      crud_format_currency(value)
    elsif config.date
      crud_format_date(value)
    elsif config.datetime
      crud_format_datetime(value)
    elsif config.enumerable
      crud_format_enum(value, record, config.name)
    else
      value
    end
  end

  def crud_display_nil_value
    content_tag(:span, "-", class: "text-muted")
  end

  def crud_display_boolean(value)
    if value
      content_tag(:span, "Ya", class: "badge bg-success")
    else
      content_tag(:span, "Tidak", class: "badge bg-secondary")
    end
  end

  def crud_format_currency(value)
    return crud_display_nil_value if value.nil?

    number = value.to_f
    formatted = if number % 1 == 0
                  number_with_delimiter(number.to_i, delimiter: ".")
    else
                  number_with_precision(number, precision: 2, delimiter: ".", separator: ",")
    end

    "Rp #{formatted}"
  end

  def crud_format_date(value)
    return crud_display_nil_value if value.nil?

    LocalizedDatetimeFormatter.date(value)
  end

  def crud_format_datetime(value)
    return crud_display_nil_value if value.nil?

    LocalizedDatetimeFormatter.datetime(value)
  end

  def crud_format_enum(value, record, column_name)
    return crud_display_nil_value if value.nil?

    record.class.human_attribute_name("#{column_name}.#{value}", default: value&.to_s&.humanize)
  end

  def crud_format_link(value, config, record = nil)
    return crud_display_nil_value if value.blank?

    url = config.link.respond_to?(:call) ? config.link.call(record) : value
    icon_class = config.options&.dig(:link_icon) || "fas fa-external-link-alt"

    if config.options&.dig(:link_icon)
      link_to(url, target: config.link_target || "_self", class: "btn btn-sm btn-outline-primary", title: value.to_s) do
        content_tag(:i, "", class: icon_class)
      end
    else
      link_to(url, target: config.link_target || "_self", class: "btn btn-sm btn-outline-primary", title: value.to_s) do
        content_tag(:i, "", class: icon_class) + " #{value}"
      end
    end
  end
end
