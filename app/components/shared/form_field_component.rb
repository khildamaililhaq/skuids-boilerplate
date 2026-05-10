# frozen_string_literal: true

class Shared::FormFieldComponent < ViewComponent::Base
  def initialize(form:, field:, label: nil, type: :text, autofocus: false, required: false, placeholder: nil, dark_mode: false)
    @form = form
    @field = field
    @label = label
    @type = type
    @autofocus = autofocus
    @required = required
    @placeholder = placeholder
    @dark_mode = dark_mode
  end
end
