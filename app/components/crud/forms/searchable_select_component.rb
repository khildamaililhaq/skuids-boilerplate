# frozen_string_literal: true

class Crud::Forms::SearchableSelectComponent < ViewComponent::Base
  def initialize(form: nil, field_name:, label:, search_url:, display_field: :name, value_field: :id,
                 selected_value: nil, selected_text: nil, required: false, placeholder: nil,
                 input_name: nil, container_class: nil, show_hint: true, auto_submit: false,
                 search_input_id: nil, dependent_input_id: nil, dependent_param: nil,
                 dependent_message: nil)
    @form = form
    @field_name = field_name
    @label = label
    @search_url = search_url
    @display_field = display_field
    @value_field = value_field
    @selected_value = selected_value
    @selected_text = selected_text
    @required = required
    @placeholder = placeholder || "Search..."
    @input_name = input_name
    @container_class = container_class || "mb-3"
    @show_hint = show_hint
    @auto_submit = auto_submit
    @custom_search_input_id = search_input_id
    @dependent_input_id = dependent_input_id
    @dependent_param = dependent_param
    @dependent_message = dependent_message
  end

  def input_id
    return @input_id if defined?(@input_id)

    @input_id = if @form
      "#{@form.object_name}_#{@field_name}"
    else
      sanitize_dom_id(@input_name || @field_name)
    end
  end

  def hidden_input_name
    return @input_name if @input_name.present?

    return unless @form

    "#{@form.object_name}[#{@field_name}]"
  end

  def search_container_data
    {
      controller: "searchable-select",
      "searchable-select-url-value": @search_url,
      "searchable-select-display-field-value": @display_field,
      "searchable-select-value-field-value": @value_field,
      "searchable-select-submit-on-change-value": @auto_submit
    }
  end

  def hint_text
    "Type at least 2 characters to search"
  end

  def show_hint?
    @show_hint
  end

  def standalone?
    @form.nil?
  end

  def container_class
    @container_class
  end

  def selected_value_present?
    @selected_value.present?
  end

  def label_target_id
    search_input_id
  end

  def search_input_id
    @custom_search_input_id || "#{input_id}_search"
  end

  private

  def sanitize_dom_id(value)
    value.to_s.gsub(/[^a-zA-Z0-9\-_:.]/, "_")
  end
end
