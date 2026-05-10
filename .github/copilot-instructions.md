# GitHub Copilot Instructions - HJ-Core ERP

## Project Overview
HJ Group soft drinks ERP. Rails 8.1, PostgreSQL, Hotwire (Turbo + Stimulus), Sidekiq. Three contexts:
- **Core View** (`namespace :core`): HQ super-admin — tenant management, product/material definitions, pricing
- **Tenant View** (`namespace :tenant`): Branch operations — sales teams, inventory, outlets, production
- **Sales API** (`namespace :api / :v1`): Android app — JWT auth, delivery orders, payments, outlet management

**Domain**: Tenants are isolated branches (HJ Owned / Franchisee / Distributor). Stock tracked across stock_points → sales carry → outlets. **Delivery = Sale** — product at outlet becomes a receivable; order closes on payment.

## Architecture

### Three Authentication Contexts (NEVER mix)
| Context | User Model | Base Controller | Auth Guard |
|---------|-----------|----------------|------------|
| Core | `CoreUser` | `Core::BaseController` | `authenticate_core_user!` — rejects if `tenant_user_signed_in?` |
| Tenant | `TenantUser` | `Tenant::BaseController` | `authenticate_tenant_user!` — rejects if `core_user_signed_in?` |
| API | `User` (STI: `SalesAcquisition`, `SalesMaintain`, `SalesDelivery`, `SalesGeneral`) | `Api::V1::BaseController < ActionController::API` | Devise-JWT bearer token |

### CRUD System — `Crud::Configurable` (Primary Pattern)
Controllers include `Crud::Configurable`, declare config via `crud_config`, then **explicitly define actions** and **create view files**:

```ruby
class Core::TenantsController < Core::BaseController
  include Crud::Configurable
  
  crud_config model: Tenant do |c|
    c.column :name, sortable: true, searchable: true
    c.column :level, sortable: true, enumerable: true  # enumerable: humanizes enum values
    c.column :created_at, sortable: true, date: true    # date/datetime/currency/boolean formatting
    c.filter :level, type: :select, options: Tenant.levels.map { |k, v| [k.humanize, k] }
    c.filter :created_at, type: :date_range             # → q[created_at_gteq], q[created_at_lteq]
    c.form_field :name, type: :string, label: "Tenant Name"
    c.form_field :product_ids, type: :searchable_checklist, route: "/core/products/autocomplete"
  end

  def index
    @q = policy_scope_for_index.ransack(params[:q])
    @tenants = Crud::QueryBuilderService.call(scope: @q.result, params: params)
  end
  # ... define show, new, create, edit, update, destroy explicitly
end
```

**View pattern** — all views wrapped in `<turbo-frame id="main_content">`:
```erb
<%# app/views/core/tenants/index.html.erb %>
<turbo-frame id="main_content">
  <%= page_title "Tenants" %>
  <%= render Crud::IndexComponent.new(**index_component_args) %>
</turbo-frame>
```

**Column DSL options**: `sortable:`, `searchable:`, `enumerable:`, `boolean:`, `currency:`, `date:`, `datetime:`, `link:`, `display_on: :index/:show`

**Filter types**: `:select`, `:text`, `:date_range`, `:number_range`, `:price_range`, `:searchable_select`

**Form field types**: `:string`, `:text`, `:email`, `:phone`, `:number`, `:price`, `:date`, `:datetime`, `:password`, `:select`, `:checkbox`, `:searchable_select` (needs `route:`), `:searchable_checklist` (needs `route:`), `:nested_searchable_checklist`, `:map_picker`, `:hidden`, `:file`. Use `use_only: :new/:edit` to restrict.

**Helper methods** provided to views: `index_component_args`, `show_component_args(@record)`, `form_component_args(@record)`

### Tab System — Registry Pattern
For tabbed show pages. Two files per tab set:

```ruby
# app/tabs/definitions/tenants_show_tab.rb — returns Array of Hashes
[{ id: "detail", title: "Detail", icon: "fa-info-circle" },
 { id: "area",   title: "Areas",  icon: "fa-map" }]

# app/tabs/paths/tenants_show_tab.rb — returns Hash of id => lambda
helpers = Rails.application.routes.url_helpers
{ detail: ->(resource) { helpers.core_tenant_path(resource) },
  area:   ->(resource) { helpers.core_tenant_areas_path(resource) } }
```

Controller: `include TabManageable` → `@tab = build_tab("tenants_show_tab", active: "detail")`
View: `<%= render TabsComponent.new(tab: @tab, resource: @tenant) %>`

### Service Layer
Services in `app/services/`, organized by domain. Inherit `ApplicationService` (uses `Dry::Initializer` + `Dry::Monads`).

**Two patterns coexist** — follow whichever the domain already uses:

1. **Dry::Monads** (stocks domain): Return `Success(value)` / `Failure(message)`. Callers check `.success?`
```ruby
module Stocks
  class AdjustQuantityService < ApplicationService
    option :stock, type: proc(&:itself)
    option :quantity_change, type: proc(&:itself)
    def call
      # ... returns Success(stock) or Failure("message")
    end
  end
end
# Usage: result = Stocks::AdjustQuantityService.call(stock: s, quantity_change: 5)
```

2. **Raise on error** (delivery_orders, payments, etc.): Raise `StandardError` or custom errors on failure
```ruby
module DeliveryOrders
  class PublishService < ApplicationService
    option :delivery_order
    def call
      # ... raises StandardError on failure, returns object on success
    end
  end
end
```

### API Conventions
- Base: `Api::V1::BaseController < ActionController::API` with `SerializeAndPaginate` concern
- Serializers: `ActiveModelSerializers` namespaced by resource — `DeliveryOrdersSerializer::Index` (lightweight) vs `DeliveryOrdersSerializer::Show` (detailed) in `app/serializers/`
- Pagination: `serialize_and_paginate(scope, serializer)` → `{ meta: { pagination }, data: [...] }`
- Swagger docs: Rswag specs in `spec/integration/` generate `swagger/v1/swagger.yaml`

### Autocomplete Pattern
Consistent across controllers — provides JSON for searchable_select/searchable_checklist fields:
```ruby
def autocomplete
  @q = Model.ransack(name_cont: params[:term])
  @records = @q.result.limit(5).select(:id, :name)
  render json: @records
end
```
Route: `resources :models { collection { get :autocomplete } }`

## File Structure Rules
- Core: `app/controllers/core/`, `app/views/core/`, inherits `Core::BaseController`
- Tenant: `app/controllers/tenant/`, `app/views/tenant/`, inherits `Tenant::BaseController`
- API: `app/controllers/api/v1/`, inherits `Api::V1::BaseController`
- Nested resources: `app/controllers/core/tenants/areas_controller.rb` → `resources :tenants { resources :areas, module: :tenants }`
- Services: `app/services/<domain>/` (e.g., `stocks/`, `delivery_orders/`, `payments/`)
- Components: `app/components/crud/` — ViewComponent with `dry-initializer`
- Tabs: `app/tabs/definitions/` + `app/tabs/paths/`
- Policies: `app/policies/` — Pundit, currently permissive (all return `true`)

## Testing

### Commands
```bash
bundle exec rspec                           # Full suite
bundle exec rspec spec/requests/            # API specs only
bundle exec rspec spec/models/tenant_spec.rb # Single file
RAILS_ENV=test rails db:migrate             # Ensure test DB is current
bundle exec rspec --format documentation    # Verbose output
```

### Test Patterns
**Web specs** (core/tenant controllers): Use Devise integration helpers
```ruby
sign_in create(:core_user)     # Core context
sign_in create(:tenant_user)   # Tenant context — factory auto-creates tenant
```

**API specs** (Rswag): Located in `spec/integration/`, use swagger_helper
```ruby
require 'swagger_helper'
path '/api/v1/outlets' do
  get('list outlets') do
    tags 'Outlets'
    security [Bearer: []]
    produces 'application/json'
    # Auth: login and extract JWT from response header
    let(:user) { create(:sales_maintain, :with_areas) }
    let(:Authorization) { "Bearer #{login_and_get_token(user)}" }
    response(200, 'successful') { run_test! }
  end
end
```

**Auth test helpers** (in `spec/support/api_helpers.rb`):
- `auth_headers(user)` → builds JWT manually, returns `{ 'Authorization' => 'Bearer ...' }`
- `login_and_get_token(user)` → POSTs to `/api/v1/login`, extracts token from response

**Key factories**: `:tenant` (traits: `:hj_own`, `:licensed`, `:distributor`, `:full_setup`), `:tenant_user` (traits: `:admin`, `:staff`), `:sales_maintain` (`:with_areas`), `:sales_delivery`. All use password `"password123"`.

## Stack
Rails 8.1, PostgreSQL, Puma, Propshaft, Importmap | Turbo, Stimulus (no React/Vue) | Devise (3 scopes), Devise-JWT | Ransack, Kaminari | ViewComponent, dry-initializer, dry-monads | Pundit, PaperTrail, Discard | Sidekiq, sidekiq-cron | ActiveModelSerializers, Rswag | WickedPDF, rqrcode | AWS S3 (ActiveStorage)

## Anti-Patterns
- Don't build search/filter forms manually — use `crud_config` DSL + `Crud::QueryBuilderService`
- Don't put business logic in controllers — extract to `app/services/<domain>/`
- Don't mix auth contexts — Core controllers reject tenant_user and vice versa
- Don't hardcode paths in tabs — use lambdas in `app/tabs/paths/`
- Don't skip Pundit — add a policy for every new resource in `app/policies/`
- Don't use React/Vue — stay Hotwire-native with Stimulus controllers in `app/javascript/controllers/`
