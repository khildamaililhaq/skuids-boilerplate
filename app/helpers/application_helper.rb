
module ApplicationHelper
  include LocalizedDatetimeHelper

  def app_logo_path
    logo_path = Rails.root.join("public", "logo.png")
    version = logo_path.exist? ? logo_path.mtime.to_i : Time.current.to_i
    "/logo.png?v=#{version}"
  end

  # Sets or gets the page title for the current view
  def page_title(title = nil)
    if title
      content_for(:title) { "Skuids ERP - #{title}" }
      # Always output the hidden span for dynamic title updates
      safe_join([
        content_tag(:span, "Skuids ERP - #{title}", id: "dynamic-title", style: "display:none;")
      ])
    else
      content_for(:title) || "Skuids ERP"
    end
  end

  def status_badge_class(status)
    case status
    when "pending"
      "warning"
    when "approved"
      "info"
    when "in_transit"
      "primary"
    when "delivered"
      "success"
    when "completed"
      "success"
    when "cancelled"
      "danger"
    else
      "secondary"
    end
  end

  def movement_badge_class(reason)
    case reason
    when "purchase"
      "success"
    when "production"
      "success"
    when "delivery"
      "info"
    when "cancellation"
      "danger"
    when "adjustment"
      "warning"
    else
      "secondary"
    end
  end
end
