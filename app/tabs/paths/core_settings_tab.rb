# Paths for core_settings_tab
# Maps each tab id to a lambda that builds the URL for settings
helpers = Rails.application.routes.url_helpers

{
  details: ->(resource) { helpers.profile_core_settings_path },
  security: ->(resource) { helpers.password_core_settings_path },
  logs: ->(resource) { helpers.log_core_settings_path }
}
