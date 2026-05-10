# frozen_string_literal: true

module LocalizedDatetimeFormatter
  module_function

  def date(value, format: :display_date)
    localize_value(value, format: format)
  end

  def datetime(value, format: :display_datetime)
    localize_value(value, format: format)
  end

  def time(value, format: :display_time)
    localize_value(value, format: format)
  end

  def datetime_input(value)
    return nil if value.nil?

    value.in_time_zone.strftime("%Y-%m-%dT%H:%M")
  end

  def localize_value(value, format:)
    return nil if value.nil?

    I18n.l(value.in_time_zone, format: format)
  end
end
