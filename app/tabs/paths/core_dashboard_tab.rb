helpers = Rails.application.routes.url_helpers

{
  overview: ->(_resource) { helpers.core_dashboard_path }
}
