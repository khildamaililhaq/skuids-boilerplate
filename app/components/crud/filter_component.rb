class Crud::FilterComponent < ViewComponent::Base
  extend Dry::Initializer

  option :q
  option :filterable_columns
  option :base_path
  option :filter_options, default: -> { {} }
  option :column_labels, default: -> { {} }
  option :preserved_params, default: -> { {} }

  # Count active filters for badge display
  def active_filter_count
    count = 0
    filterable_columns.each do |col|
      if col.is_a?(Hash)
        field = col.keys.first
        filter_type = col.values.first
        if [ :date_range, :number_range, :price_range ].include?(filter_type)
          count += 1 if filter_value("#{field}_gteq").present?
          count += 1 if filter_value("#{field}_lteq").present?
        elsif filter_type == :searchable_select
          count += 1 if searchable_filter_value(field).present?
        else
          count += 1 if filter_value(field).present?
        end
      else
        count += 1 if filter_value(col).present?
      end
    end
    count
  end

  # Get current value for a filter column from URL params or Ransack object
  def filter_value(col, type: nil)
    val = if view_context.params[:q].is_a?(Hash)
      lookup_filter_param(col)
    else
      q.send(col) rescue nil
    end
    if type == :date && val.present?
      if val.is_a?(Date) || val.is_a?(Time) || val.is_a?(DateTime)
        val.strftime("%Y-%m-%d")
      else
        val.to_s
      end
    else
      val
    end
  end

  def searchable_filter_component(field, container_class:, input_id:)
    route = filter_options.dig(field, :route)
    route = route.call if route.respond_to?(:call)

    Crud::Forms::SearchableSelectComponent.new(
      field_name: field,
      input_name: "q[#{field}_eq]",
      label: column_labels[field] || field.to_s.titleize,
      search_url: route,
      display_field: filter_options.dig(field, :display_field) || "name",
      value_field: filter_options.dig(field, :value_field) || "id",
      selected_value: searchable_filter_value(field),
      selected_text: searchable_filter_text(field),
      placeholder: filter_options.dig(field, :placeholder) || "Cari...",
      container_class: container_class,
      show_hint: false,
      auto_submit: true,
      search_input_id: input_id
    )
  end

  def searchable_filter_value(field)
    filter_value("#{field}_eq")
  end

  def searchable_filter_text(field)
    value = searchable_filter_value(field)
    return if value.blank?

    model_name = field.to_s.sub(/_id$/, "").classify
    model_class = model_name.safe_constantize
    display_field = filter_options.dig(field, :display_field) || :name

    return value unless model_class && display_field.to_s.exclude?(".")

    record = model_class.find_by(id: value)
    return value unless record

    record.public_send(display_field)
  rescue StandardError
    value
  end

  private

  def lookup_filter_param(col)
    keys = [ col.to_s, col.to_sym ]

    unless col.to_s.match?(/_(eq|cont|gteq|lteq)\z/)
      keys.concat([ "#{col}_eq", :"#{col}_eq", "#{col}_cont", :"#{col}_cont" ])
    end

    keys.each do |key|
      value = view_context.params[:q][key]
      return value if value.present?
    end

    nil
  end
end
