# frozen_string_literal: true

class ApplicationSerializer < ActiveModel::Serializer
  DATETIME_NAME_PATTERNS = [ /_at\z/, /_time\z/ ].freeze

  class << self
    def attributes(*attrs)
      super
      attrs.each { |attr| define_localized_temporal_attribute(attr) }
    end

    private

    def define_localized_temporal_attribute(attr)
      return if instance_methods(false).include?(attr.to_sym)

      name = attr.to_s
      return unless datetime_attribute_name?(name)

      define_method(attr) do
        format_temporal_attribute(name, object.public_send(attr))
      end
    end

    def datetime_attribute_name?(name)
      DATETIME_NAME_PATTERNS.any? { |pattern| name.match?(pattern) }
    end
  end

  private

  def format_temporal_attribute(name, value)
    return nil if value.nil?
    return value unless datetime_value?(value)

    LocalizedDatetimeFormatter.datetime(value)
  end

  def datetime_value?(value)
    value.is_a?(Time) || value.is_a?(DateTime) || value.is_a?(ActiveSupport::TimeWithZone)
  end
end
