# frozen_string_literal: true

class Shared::SubmitButtonComponent < ViewComponent::Base
  def initialize(label: "Sign in", loading: false, dark_mode: false)
    @label = label
    @loading = loading
    @dark_mode = dark_mode
  end
end
