# frozen_string_literal: true

class Crud::Forms::MapPickerComponent < ViewComponent::Base
  def initialize(form:, lat_field: :lat, long_field: :long, label: "Location", current_lat: nil, current_long: nil, allow_manual: false)
    @form = form
    @lat_field = lat_field
    @long_field = long_field
    @label = label
    @current_lat = current_lat || -6.200000
    @current_long = current_long || 106.816666
    @allow_manual = allow_manual
  end

  def map_id
    "map_#{@form.object_name}"
  end

  def lat_input_id
    "#{@form.object_name}_#{@lat_field}"
  end

  def long_input_id
    "#{@form.object_name}_#{@long_field}"
  end
end
