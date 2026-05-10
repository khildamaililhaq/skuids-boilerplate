# frozen_string_literal: true

class Crud::QueryBuilderService < ApplicationService
    option :scope
    option :params, default: -> { {} }

    def call
      result = scope
      result = apply_sorting(result)
      apply_pagination(result)
    end

    private

    def apply_sorting(result)
      if sortable_params.present?
        sort_column = sortable_params[:column].to_s
        sort_direction = sortable_params[:direction]&.downcase == "desc" ? "desc" : "asc"

        ordered = apply_safe_sort(result, sort_column, sort_direction)
        return ordered if ordered
        result.order(updated_at: :desc)
      else
        # Default sorting: updated_at descending
        result.order(updated_at: :desc)
      end
    end

    def apply_pagination(result)
      page = params[:page] || 1
      per_page = params[:per_page] || 10

      result.page(page).per(per_page)
    end

    def sortable_params
      return {} unless params[:sort].present?

      {
        column: params[:sort],
        direction: params[:direction] || "asc"
      }
    end

    def apply_safe_sort(result, sort_column, sort_direction)
      return nil unless sort_column.match?(/\A[a-zA-Z0-9_]+(\.[a-zA-Z0-9_]+)?\z/)

      if sort_column.include?(".")
        association_name, column_name = sort_column.split(".", 2)
        association = result.klass.reflect_on_association(association_name.to_sym)
        return nil unless association
        return nil unless association.klass.column_names.include?(column_name)

        result = result.left_joins(association_name.to_sym)
        table = association.klass.arel_table
        return result.order(sort_direction == "desc" ? table[column_name].desc : table[column_name].asc)
      end

      return nil unless result.klass.column_names.include?(sort_column)

      table = result.klass.arel_table
      result.order(sort_direction == "desc" ? table[sort_column].desc : table[sort_column].asc)
    end
end
