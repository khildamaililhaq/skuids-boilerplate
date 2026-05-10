module CrudHelper
  # Extract current filter params from q (for preserving in search form)
  def current_filter_params(q, filterable_columns)
    return {} unless q

    url_params = {}
    filterable_columns.each do |col|
      if col.is_a?(Hash)
        field = col.keys.first
        filter_type = col.values.first
        if %i[date_range number_range price_range].include?(filter_type)
          gteq = safe_get_ransack_value(q, "#{field}_gteq")
          lteq = safe_get_ransack_value(q, "#{field}_lteq")
          url_params["#{field}_gteq"] = gteq if gteq.present?
          url_params["#{field}_lteq"] = lteq if lteq.present?
        elsif filter_type == :searchable_select
          value = safe_get_ransack_value(q, "#{field}_eq")
          url_params["#{field}_eq"] = value if value.present?
        end
      else
        val = safe_get_ransack_value(q, col)
        url_params[col] = val if val.present?
      end
    end
    url_params
  end

  # Safe extraction of Ransack values
  def safe_get_ransack_value(q, col)
    q.send(col)
  rescue StandardError
    nil
  end

  # Extract current search params from q (for preserving in filter form)
  def current_search_params(q, searchable_columns)
    return {} unless q

    url_params = {}
    searchable_columns.each do |col|
      val = safe_get_ransack_value(q, col)
      url_params[col] = val if val.present?
    end
    url_params
  end

  # Build sort options for URL
  def build_sort_params(column, current_sort, current_direction, per_page, params_q: nil, extra_params: nil)
    url_params = {}

    # Preserve search and filter params from params[:q]
    if params_q.present?
      # Safely convert ActionController::Parameters to a hash
      safe_params_q = params_q.respond_to?(:to_unsafe_h) ? params_q.to_unsafe_h : params_q

      safe_params_q.each do |key, value|
        # Skip blank values, but keep false values (e.g. for boolean filters)
        next if value.blank? && value != false
        url_params["q[#{key}]"] = value
      end
    end

    # Preserve extra params (e.g. tab)
    if extra_params.is_a?(Hash)
      extra_params.each do |key, value|
        url_params[key] = value
      end
    end

    # Preserve per_page
    url_params[:per_page] = per_page if per_page.present? && per_page.to_i != 10

    # Add sort params
    url_params[:sort] = column
    url_params[:direction] = (current_sort.to_s == column.to_s && current_direction == "asc") ? "desc" : "asc"
    url_params[:page] = 1 # Reset to first page when sorting

    url_params
  end

  # Format filter values for display
  def format_filter_value(value)
    case value
    when Array
      value.join(", ")
    when Date, Time
      value.strftime("%Y-%m-%d")
    when TrueClass
      "Ya"
    when FalseClass
      "Tidak"
    when NilClass
      "—"
    else
      value.to_s
    end
  end
end
