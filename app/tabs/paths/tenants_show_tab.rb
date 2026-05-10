helpers = Rails.application.routes.url_helpers

{
  detail:            ->(resource) { helpers.core_tenant_path(resource) },
  area:              ->(resource) { helpers.core_tenant_areas_path(resource) },
  user:              ->(resource) { helpers.core_tenant_users_path(resource) },
  sales_acquisition: ->(resource) { helpers.core_tenant_sales_acquisitions_path(resource) },
  sales_maintain:    ->(resource) { helpers.core_tenant_sales_maintains_path(resource) },
  sales_delivery:    ->(resource) { helpers.core_tenant_sales_deliveries_path(resource) },
  sales_general:     ->(resource) { helpers.core_tenant_sales_generals_path(resource) }
}
