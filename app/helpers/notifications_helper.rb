# frozen_string_literal: true

module NotificationsHelper
  def notification_resource_link(notification, context)
    return unless notification.notifiable.present?

    resource = notification.notifiable
    resource_name = notification.notifiable_type

    begin
      path_prefix = context == :core ? "core_" : "tenant_"
      
      # Try to generate a generic path if possible, or fallback to type badge
      if resource.respond_to?(:model_name)
        model_name = resource.model_name.singular
        path_name = "#{path_prefix}#{model_name}_path"
        
        if main_app.respond_to?(path_name)
          label = resource.respond_to?(:name) ? resource.name : "#{resource_name} ##{resource.id}"
          link_to label, main_app.send(path_name, resource), class: "btn btn-sm btn-outline-primary"
        else
          content_tag(:span, resource_name, class: "badge bg-secondary")
        end
      else
        content_tag(:span, resource_name, class: "badge bg-secondary")
      end
    rescue StandardError => _e
      content_tag(:span, resource_name, class: "badge bg-secondary")
    end
  end
end
