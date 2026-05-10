class Crud::SearchComponent < ViewComponent::Base
  extend Dry::Initializer

  option :q
  option :searchable_columns
  option :base_path
  option :column_labels, default: -> { {} }
  option :preserved_params, default: -> { {} }

  # Get current value for a search column
  def search_value(col)
    if defined?(view_context)
      params_q = view_context.params[:q]
      if params_q.respond_to?(:to_unsafe_h)
        params_q = params_q.to_unsafe_h
      end

      if params_q.is_a?(Hash)
        return params_q[col.to_s] if params_q.key?(col.to_s)
        return params_q[col.to_sym] if params_q.key?(col.to_sym)
      end
    end

    return nil unless q

    # Try to get value directly from Ransack search object
    # Ransack automatically creates methods for predicates like name_cont
    col_method = col.to_s
    return q.public_send(col_method) if q.respond_to?(col_method)

    nil
  end
end
