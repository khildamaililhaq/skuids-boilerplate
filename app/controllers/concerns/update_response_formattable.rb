# frozen_string_literal: true

module UpdateResponseFormattable
  extend ActiveSupport::Concern

  private

  def respond_update_success(record:, permitted_params:, success_message:, html_redirect_path:, html_status: :see_other)
    attribute_name = updated_attribute_name(permitted_params)
    value = updated_attribute_value(record, attribute_name)

    respond_to do |format|
      yield(format) if block_given?

      format.json do
        render json: {
          id: record.id,
          attribute: attribute_name,
          value: value,
          message: success_message
        }, status: :ok
      end

      format.html { redirect_to html_redirect_path, notice: success_message, status: html_status }
    end
  end

  def respond_update_failure(record:, error_message:, html_template: :edit, html_status: :unprocessable_entity)
    respond_to do |format|
      yield(format) if block_given?

      format.json do
        render json: {
          errors: record.errors.full_messages,
          message: error_message
        }, status: :unprocessable_entity
      end

      format.html { render html_template, status: html_status }
    end
  end

  def updated_attribute_name(permitted_params)
    permitted_params.keys.first&.to_sym
  end

  def updated_attribute_value(record, attribute_name)
    return nil unless attribute_name && record.respond_to?(attribute_name)

    record.public_send(attribute_name)
  end
end
