helpers = Rails.application.routes.url_helpers

{
  general: ->(resource) { helpers.edit_core_tenant_path(resource, tab: "general") }
}
