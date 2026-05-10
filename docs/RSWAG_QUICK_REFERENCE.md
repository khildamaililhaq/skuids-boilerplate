# Rswag Quick Reference Guide

## Pattern for API Request Specs

### Basic Structure

```ruby
require 'swagger_helper'

RSpec.describe 'API::V1::ResourceName', type: :request do
  # Setup let bindings for test data
  let(:tenant) { create(:tenant) }
  let(:user) { create(:user, tenant: tenant) }
  
  path "/api/v1/resources" do
    get "Description of endpoint" do
      tags "ResourceName"
      produces "application/json"
      security [ Bearer: [] ]
      description "Detailed description of what this endpoint does"
      
      # Parameters
      parameter name: :filter_param, in: :query, type: :string, 
                required: false, description: "Description"
      
      # Avoid 'page' and 'per_page' - they conflict with RSpec internals!
      
      response "200", "Success description" do
        # IMPORTANT: Authorization MUST come first, before 'before' block
        let(:Authorization) do
          post '/api/v1/login', 
               params: { username: 'testuser', password: 'password123' }, 
               headers: { 'Content-Type' => 'application/json' }, 
               as: :json
          response.headers['Authorization']
        end
        
        # Setup test data AFTER Authorization
        before do
          user
          create_list(:resource, 3, user: user)
        end
        
        # Define response schema
        schema type: :object, properties: {
          data: {
            type: :array,
            items: {
              type: :object,
              properties: {
                id: { type: :integer },
                name: { type: :string },
                created_at: { type: :string, format: "date-time" }
              }
            }
          },
          meta: {
            type: :object,
            properties: {
              current_page: { type: :integer },
              total_pages: { type: :integer },
              total_count: { type: :integer }
            }
          }
        }
        
        run_test!
      end
      
      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid_token" }
        
        schema type: :object, properties: {
          error: { type: :string }
        }
        
        run_test!
      end
    end
  end
end
```

## Common Patterns

### Authentication (200 responses)
```ruby
let(:Authorization) do
  post '/api/v1/login', 
       params: { username: 'testuser', password: 'password123' }, 
       headers: { 'Content-Type' => 'application/json' }, 
       as: :json
  response.headers['Authorization']
end
```

### Unauthorized (401 responses)
```ruby
let(:Authorization) { "Bearer invalid_token" }
# OR
let(:Authorization) { nil }
```

### Path Parameters
```ruby
path "/api/v1/resources/{id}" do
  parameter name: :id, in: :path, type: :integer, required: true
  
  get "Show resource" do
    response "200", "Found" do
      let(:Authorization) { ... }
      let(:id) { resource.id }  # Define the parameter value
      
      before do
        resource  # Ensure resource exists
      end
      
      run_test!
    end
  end
end
```

### Query Parameters
```ruby
parameter name: :status, in: :query, type: :string, 
          enum: ["active", "inactive"], required: false
parameter name: :from_date, in: :query, type: :string, 
          format: :date, required: false
parameter name: :user_id, in: :query, type: :integer, required: false
```

**AVOID:** `page` and `per_page` parameters (RSpec naming conflict)

### Request Body (POST/PATCH)
```ruby
post "Create resource" do
  parameter name: :resource, in: :body, schema: {
    type: :object,
    properties: {
      name: { type: :string, example: 'Resource Name' },
      status: { type: :string, enum: ['active', 'inactive'] },
      tags: { type: :array, items: { type: :string } }
    },
    required: ['name']
  }
  
  response "201", "Created" do
    let(:Authorization) { ... }
    let(:resource) do
      {
        name: 'Test Resource',
        status: 'active',
        tags: ['tag1', 'tag2']
      }
    end
    
    run_test!
  end
end
```

## Schema Type Reference

### Date/Time Fields
```ruby
# Plain date (e.g., "2024-01-15")
{ type: :string, format: "date" }

# Full datetime (e.g., "2024-01-15T10:30:00Z")
{ type: :string, format: "date-time" }
```

### Nullable Fields
```ruby
{ type: :string, nullable: true }
{ type: :integer, nullable: true }
```

### Numbers
```ruby
# Integer
{ type: :integer }

# Float/Decimal
{ type: :number, format: :float }
{ type: :number, format: :double }

# NOTE: If API returns strings, use string type!
# Common mistake: lat/long often stored as strings
{ type: :string }  # for "1.3521" (not { type: :number })
```

### Arrays
```ruby
{
  type: :array,
  items: {
    type: :object,
    properties: { id: { type: :integer } }
  }
}
```

### Enums
```ruby
{ type: :string, enum: ["pending", "completed", "cancelled"] }
```

## Common Response Codes

```ruby
response "200", "Success" do ... end
response "201", "Created" do ... end
response "204", "No Content" do ... end
response "401", "Unauthorized" do ... end
response "403", "Forbidden" do ... end
response "404", "Not Found" do ... end
response "422", "Unprocessable Entity" do ... end
response "500", "Internal Server Error" do ... end
```

## Execution Order (CRITICAL!)

```ruby
response "200", "Success" do
  # 1. Authorization let binding (evaluated when needed)
  let(:Authorization) do
    post '/api/v1/login', ...
    response.headers['Authorization']
  end
  
  # 2. Path/query parameter let bindings
  let(:id) { resource.id }
  let(:status) { 'active' }
  
  # 3. Before block (runs before test execution)
  before do
    user
    resource
    create_list(:item, 3)
  end
  
  # 4. Schema definition
  schema type: :object, properties: { ... }
  
  # 5. Execute test
  run_test!
end
```

**IMPORTANT:** 
- Let bindings for Authentication must be defined BEFORE before blocks
- Before blocks must create all necessary data
- Let bindings are lazy-evaluated (only when referenced)

## Generating Swagger Docs

```bash
# Run all specs and generate swagger.yaml
bundle exec rails rswag:specs:swaggerize

# Output location
swagger/v1/swagger.yaml
```

## Troubleshooting

### "undefined method 'page'" Error
**Cause:** Using `parameter name: :page` conflicts with RSpec
**Solution:** Remove page/per_page parameters from spec

### "Authorization header not present" Error
**Cause:** Authorization let binding evaluated before login POST completes
**Solution:** Ensure Authorization block actually performs the login and returns header

### Schema Validation Failures
**Cause:** Schema type doesn't match actual API response
**Solution:** Check actual response in error message, update schema to match

### "Expected ... to match schema" Error
**Cause:** Missing nullable: true, wrong format, or type mismatch
**Solution:** 
- Add `nullable: true` for fields that can be null
- Use `format: "date"` not `"date-time"` if API returns plain dates
- Match exact types (string vs number)

## Reference Files

- `spec/requests/api/v1/outlets_spec.rb` - Complex example with auth
- `spec/requests/api/v1/locations_spec.rb` - 401 handling
- `spec/requests/api/v1/assignments_spec.rb` - Recently converted
- `spec/requests/api/v1/notifications_spec.rb` - Recently converted

## Testing Your Spec

```bash
# Run specific spec
bundle exec rspec spec/requests/api/v1/your_spec.rb

# Run with documentation format
bundle exec rspec spec/requests/api/v1/your_spec.rb --format documentation

# Run and generate swagger
bundle exec rails rswag:specs:swaggerize
```
