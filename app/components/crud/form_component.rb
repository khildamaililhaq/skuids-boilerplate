# frozen_string_literal: true

class Crud::FormComponent < ViewComponent::Base
  extend Dry::Initializer

  option :record
  option :fillable_columns
  option :cancel_url
  option :form_url
  option :submit_label, default: -> { "Simpan" }
  option :nested_attributes, default: -> { {} }

  def form_title
    record.persisted? ? "Ubah Data" : "Tambah Data Baru"
  end

  # Check if field should be rendered
  def render_field?(field_name, field_config)
    return true unless field_config[:use_only]

    if record.persisted?
      field_config[:use_only] == :edit
    else
      field_config[:use_only] == :new
    end
  end

  # Get input type for HTML
  def input_type_for(field_type)
    case field_type
    when :string then :text
    when :text then :text
    when :email then :email
    when :phone then :tel
    when :number then :number
    when :currency then :number
    when :date then :date
    when :datetime then :datetime_local
    when :password then :password
    else :text
    end
  end

  # Check if field is a select type
  def select_field?(field_config)
    field_config[:type] == :select
  end

  # Check if field is a boolean/checkbox type
  def boolean_field?(field_config)
    field_config[:type] == :boolean
  end

  # Check if field is a textarea type
  def textarea_field?(field_config)
    field_config[:type] == :text
  end

  # Check if field is a currency type
  def currency_field?(field_config)
    field_config[:type] == :currency
  end

  # Check if field is a searchable select type
  def searchable_select_field?(field_config)
    field_config[:type] == :searchable_select
  end

  # Check if field is a searchable checklist type (many-to-many)
  def searchable_checklist_field?(field_config)
    field_config[:type] == :searchable_checklist
  end

  # Check if field is a nested searchable checklist type (nested attributes)
  def nested_searchable_checklist_field?(field_config)
    field_config[:type] == :nested_searchable_checklist
  end

  # Check if field is a map picker type
  def map_picker_field?(field_config)
    field_config[:type] == :map_picker
  end

  def map_picker_allow_manual?(field_config)
    allow_manual = field_config[:allow_manual]
    return record.persisted? if allow_manual == :edit
    return record.new_record? if allow_manual == :new

    !!allow_manual
  end

  # Check if field is a hidden type
  def hidden_field?(field_config)
    field_config[:type] == :hidden
  end

  # Check if field is a file type
  def file_field?(field_config)
    field_config[:type] == :file
  end

  # Get field options for select
  def field_options(field_config)
    opts = field_config[:options]
    return opts.call if opts.respond_to?(:call)

    opts || []
  end

  # Get field placeholder
  def field_placeholder(field_config)
    field_config[:placeholder]
  end

  # Get field prompt for select
  def field_prompt(field_config)
    field_config[:prompt]
  end

  # Check if nested attributes config exists
  def has_nested_attributes?
    nested_attributes.present?
  end

  # Get nested items for display
  def nested_items(association_name)
    record.public_send(association_name) if record.respond_to?(association_name)
  end

  # Get nested attribute field config
  def nested_field_config(association_name)
    nested_attributes[association_name.to_sym] || {}
  end
end
