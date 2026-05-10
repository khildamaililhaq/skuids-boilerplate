# frozen_string_literal: true

module LocalizedDatetimeHelper
  def format_localized_date(value, blank: "-")
    LocalizedDatetimeFormatter.date(value) || blank
  end

  def format_localized_datetime(value, blank: "-")
    LocalizedDatetimeFormatter.datetime(value) || blank
  end

  def format_localized_time(value, blank: "-")
    LocalizedDatetimeFormatter.time(value) || blank
  end

  def format_localized_datetime_input(value)
    LocalizedDatetimeFormatter.datetime_input(value)
  end
end
