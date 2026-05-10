helpers = Rails.application.routes.url_helpers

{
  overview: ->(_resource) { helpers.tenant_dashboard_path }
}
