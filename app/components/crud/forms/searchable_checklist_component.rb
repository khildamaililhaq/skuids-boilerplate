# frozen_string_literal: true

class Crud::Forms::SearchableChecklistComponent < ViewComponent::Base
  def initialize(form:, field_name:, label:, search_url:, display_field: :name, value_field: :id, selected_values: [], placeholder: nil)
    @form = form
    @field_name = field_name
    @label = label
    @search_url = search_url
    @display_field = display_field.to_sym
    @value_field = value_field.to_sym
    @selected_values = Array(selected_values).reject(&:blank?).map { |v| v.is_a?(String) && v =~ /^\d+$/ ? v.to_i : v }.compact
    @placeholder = placeholder || "Search and select..."
  end

  def input_id
    "#{@form.object_name}_#{@field_name}"
  end

  def search_input_id
    "#{input_id}_search"
  end

  def field_name_for_form
    @field_name.to_s.gsub(/_ids$/, "_ids")
  end

  def selected_items
    @selected_values.map do |item|
      if item.respond_to?(@value_field) && item.respond_to?(@display_field)
        # ActiveRecord object
        { id: item.public_send(@value_field), name: item.public_send(@display_field) }
      elsif item.is_a?(Hash)
        { id: item[@value_field] || item[@value_field.to_s], name: item[@display_field] || item[@display_field.to_s] }
      else
        { id: item, name: item }
      end
    end
  end
end
