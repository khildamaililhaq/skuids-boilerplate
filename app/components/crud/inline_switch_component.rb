# frozen_string_literal: true

class Crud::InlineSwitchComponent < ViewComponent::Base
  extend Dry::Initializer

  option :record
  option :attribute_name
  option :value
  option :patch_path
  option :can_update, default: -> { true }

  def render?
    true
  end

  def switch_id
    "inline-switch-#{record.class.name.downcase}-#{record.id}-#{attribute_name}"
  end

  def badge_class
    value ? "bg-success" : "bg-secondary"
  end

  def display_text
    value ? "Ya" : "Tidak"
  end

  def icon_class
    value ? "fas fa-check" : "fas fa-times"
  end

  def disabled?
    !can_update
  end
end
