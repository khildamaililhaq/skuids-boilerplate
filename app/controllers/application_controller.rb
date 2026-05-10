class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include SnackbarStream

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Pundit: whitelist approach - raise error if authorization is not performed
  # after_action :verify_authorized, except: :index
  # after_action :verify_policy_scoped, only: :index

  after_action :set_turbo_frame_snackbar_headers

  # Handle Pundit authorization errors
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  def set_turbo_frame_snackbar_headers
    return unless request.headers["Turbo-Frame"].present?

    notice_message = flash[:notice].presence || flash.now[:notice].presence
    alert_message = flash[:alert].presence || flash.now[:alert].presence

    response.set_header("X-Snackbar-Notice", notice_message) if notice_message.present?
    response.set_header("X-Snackbar-Alert", alert_message) if alert_message.present?
  end

  # Pundit requires a current_user method to work with policies
  # This returns the authenticated user based on the current context
  def current_user
    current_core_user || current_tenant_user || current_sales_user
  end

  # Helper to get the current sales user (any type)
  def current_sales_user
    nil  # Will be implemented in API controllers if needed
  end

  def user_not_authorized
    respond_to do |format|
      format.turbo_stream do
        render_turbo_stream_snackbar(
          type: :danger,
          message: "Anda tidak memiliki izin untuk melakukan aksi ini.",
          status: :forbidden
        )
      end
      format.html do
        flash[:alert] = "Anda tidak memiliki izin untuk melakukan aksi ini."
        redirect_back(fallback_location: root_path, status: :see_other)
      end
    end
  end
end
