# API Request Spec Standard (Rswag Format)

## Purpose
This document defines the standard format for all API request specs in this project. All specs MUST follow this format to:
1. Generate Swagger/OpenAPI documentation automatically
2. Provide clear API contract documentation
3. Ensure consistent test structure across the codebase

## Core Principles

### 1. Always Use `swagger_helper`
```ruby
require "swagger_helper"  # NOT "rails_helper"
```

### 2. Rswag DSL Structure
All API specs use Rswag's declarative DSL:
- `path` blocks define endpoints
- HTTP method blocks (`get`, `post`, `patch`, `delete`) define operations
- `response` blocks define expected responses
- `run_test!` executes the test

### 3. Authentication Pattern
```ruby
# Use `as: :json` to send JSON body
let(:Authorization) do
  post '/api/v1/login', 
       params: { username: 'testuser', password: 'password123' }, 
       headers: { 'Content-Type' => 'application/json' }, 
       as: :json  # THIS IS CRITICAL
  response.headers['Authorization']
end
```

**WRONG:**
```ruby
# Missing `as: :json` causes params to be sent as form data
post '/api/v1/login', 
     params: { username: user.username, password: 'password123' }, 
     headers: { 'Content-Type' => 'application/json' }
```

## Standard Template

### Full CRUD Example

```ruby
require "swagger_helper"

RSpec.describe "Api::V1::Resources", type: :request do
  # Setup test data
  let(:tenant) { create(:tenant) }
  let(:user) { create(:sales_maintain, username: 'testuser', password: 'password123', password_confirmation: 'password123', tenant: tenant) }
  let(:resource) { create(:resource, tenant: tenant) }

  # Define endpoint path
  path "/api/v1/resources" do
    
    # INDEX action
    get "List resources with filtering and pagination" do
      tags "Resources"
      produces "application/json"
      security [ Bearer: [] ]
      description "Retrieves a paginated list of resources for the current tenant."

      # Query parameters
      parameter name: :status, in: :query, type: :string, required: false, description: "Filter by status"
      parameter name: :page, in: :query, type: :integer, required: false, description: "Page number"
      parameter name: :per_page, in: :query, type: :integer, required: false, description: "Records per page (default: 20)"

      response "200", "Resources retrieved successfully" do
        # Authentication token
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        before do
          user
          create_list(:resource, 3, tenant: tenant)
        end

        # Response schema
        schema type: :object, properties: {
          data: {
            type: :array,
            items: {
              type: :object,
              properties: {
                id: { type: :integer },
                name: { type: :string },
                status: { type: :string },
                created_at: { type: :string, format: "date-time" }
              }
            }
          },
          meta: {
            type: :object,
            properties: {
              current_page: { type: :integer },
              total_page: { type: :integer },
              total_data: { type: :integer },
              per_page: { type: :integer }
            }
          }
        }

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['data']).to be_an(Array)
        end
      end

      response "401", "Unauthorized - Invalid or missing token" do
        run_test!
      end
    end

    # CREATE action
    post "Create a new resource" do
      tags "Resources"
      produces "application/json"
      consumes "application/json"
      security [ Bearer: [] ]
      description "Creates a new resource"

      # Request body parameter
      parameter name: :resource, in: :body, required: true, schema: {
        type: :object,
        properties: {
          name: { type: :string, description: "Resource name" },
          status: { type: :string, enum: ["active", "inactive"] }
        },
        required: ["name"]
      }

      response "201", "Resource created successfully" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:resource) { { name: "Test Resource", status: "active" } }

        before { user }

        schema type: :object, properties: {
          id: { type: :integer },
          name: { type: :string },
          status: { type: :string },
          created_at: { type: :string, format: "date-time" }
        }

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['id']).to be_present
        end
      end

      response "422", "Invalid parameters" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:resource) { { name: nil } }

        before { user }

        run_test!
      end
    end
  end

  # SHOW/UPDATE/DELETE actions
  path "/api/v1/resources/{id}" do
    parameter name: :id, in: :path, type: :integer, required: true, description: "Resource ID"

    get "Retrieve a resource" do
      tags "Resources"
      produces "application/json"
      security [ Bearer: [] ]

      response "200", "Resource retrieved successfully" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { resource.id }

        before do
          user
          resource
        end

        schema type: :object, properties: {
          id: { type: :integer },
          name: { type: :string }
        }

        run_test!
      end

      response "404", "Resource not found" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { 99999 }

        before { user }

        run_test!
      end
    end

    patch "Update a resource" do
      tags "Resources"
      consumes "application/json"
      produces "application/json"
      security [ Bearer: [] ]

      parameter name: :resource, in: :body, schema: {
        type: :object,
        properties: {
          name: { type: :string }
        }
      }

      response "200", "Resource updated successfully" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { resource.id }
        let(:resource_params) { { name: "Updated" } }

        before do
          user
          resource
        end

        run_test!
      end
    end

    delete "Delete/Cancel a resource" do
      tags "Resources"
      produces "application/json"
      security [ Bearer: [] ]

      response "200", "Resource deleted successfully" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { resource.id }

        before do
          user
          resource
        end

        run_test!
      end
    end
  end

  # CUSTOM ACTIONS (member routes)
  path "/api/v1/resources/{id}/custom_action" do
    parameter name: :id, in: :path, type: :integer, required: true

    post "Perform custom action" do
      tags "Resources"
      produces "application/json"
      security [ Bearer: [] ]
      description "Performs a custom action on the resource"

      response "200", "Action successful" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { resource.id }

        before do
          user
          resource
        end

        run_test!
      end

      response "422", "Action failed" do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        let(:id) { invalid_resource.id }

        before do
          user
          invalid_resource
        end

        run_test!
      end
    end
  end
end
```

## Key Rules

### 1. File Structure
```
spec/
  requests/
    api/
      v1/
        resource_name_spec.rb  # Use plural form, ends with _spec.rb
```

### 2. Authentication
- Always use `as: :json` when posting login
- Store token in `let(:Authorization)` block
- Include `security [ Bearer: [] ]` in each endpoint requiring auth

### 3. Request Parameters
- Query params: `parameter name: :field, in: :query`
- Path params: `parameter name: :id, in: :path`
- Body params: `parameter name: :model, in: :body, schema: { ... }`

### 4. Response Schemas
- Always define complete schema
- Use proper JSON Schema types
- Include all fields that API returns
- Mark optional fields with `nullable: true`

### 5. Test Data
- Use `let` blocks for test data
- Create data in `before` blocks
- Use factories with explicit attributes

### 6. Response Testing
- Use `run_test!` to execute test
- Add custom assertions in `run_test! do |response|` block
- Parse JSON: `data = JSON.parse(response.body)`

## Common Patterns

### Filtering
```ruby
parameter name: :status, in: :query, type: :string, enum: ["draft", "approved"], required: false
parameter name: :user_id, in: :query, type: :integer, required: false
```

### Pagination
```ruby
parameter name: :page, in: :query, type: :integer, required: false
parameter name: :per_page, in: :query, type: :integer, required: false
```

### Nested Attributes
```ruby
parameter name: :order, in: :body, schema: {
  type: :object,
  properties: {
    items_attributes: {
      type: :array,
      items: {
        type: :object,
        properties: {
          product_id: { type: :integer },
          quantity: { type: :integer }
        }
      }
    }
  }
}
```

### State Transitions
```ruby
post "Approve order" do
  description "Transitions order from draft to approved status"
  
  response "200", "Order approved" do
    # ... setup approved-able order
  end
  
  response "422", "Invalid state transition" do
    # ... setup order in wrong state
  end
end
```

## Checklist for New API Specs

- [ ] Use `require "swagger_helper"`
- [ ] Define `tags` for grouping in Swagger UI
- [ ] Include `security [ Bearer: [] ]` for authenticated endpoints
- [ ] Use `as: :json` in authentication helper
- [ ] Define complete request schemas for POST/PATCH
- [ ] Define complete response schemas with proper types
- [ ] Test success cases (200, 201)
- [ ] Test error cases (401, 404, 422)
- [ ] Include descriptions for all parameters
- [ ] Use `run_test!` to execute tests
- [ ] Add custom assertions when needed

## Generating Swagger Docs

After writing specs, generate Swagger documentation:

```bash
rails rswag:specs:swaggerize
```

This creates/updates `swagger/v1/swagger.yaml` which can be viewed in Swagger UI.

## References

- Existing specs: `spec/requests/api/v1/assignments_spec.rb`
- Rswag documentation: https://github.com/rswag/rswag
- OpenAPI 3.0 Spec: https://swagger.io/specification/
