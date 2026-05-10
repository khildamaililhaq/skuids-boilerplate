# frozen_string_literal: true

module SnackbarStream
  extend ActiveSupport::Concern

  private

  def turbo_stream_snackbar(type:, message:)
    turbo_stream.append(
      "snackbar_events",
      partial: "layouts/snackbar_event",
      locals: { type: type, message: message }
    )
  end

  def render_turbo_stream_snackbar(type:, message:, status: :ok)
    render turbo_stream: turbo_stream_snackbar(type: type, message: message), status: status
  end
end
