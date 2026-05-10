# Inline Boolean Switch Editing in CRUD Lists

## Overview
Boolean attributes in CRUD list tables can now be edited inline using a clickable switch component. The feature is enabled by default for all boolean columns and uses Turbo Streams to send PATCH requests for updates.

## Features
- ✅ **Inline Editing**: Click a switch to toggle a boolean value without leaving the list
- ✅ **Optimistic UI**: Switch toggles immediately for snappy UX; rolls back on error
- ✅ **Authorization**: Switches are disabled if user lacks permission to update
- ✅ **Error Handling**: Toast notifications for validation, permission, and network errors
- ✅ **Backward Compatible**: Static badges still rendered for disabled columns

## Configuration

### Enable (Default Behavior)
All boolean columns are inline editable by default:

```ruby
class Core::TenantsController < Core::BaseController
  include Crud::Configurable
  
  crud_config model: Tenant do |c|
    c.column :is_active, label: "Active", sortable: true, boolean: true  # Inline editable ✓
    c.column :name, label: "Name", sortable: true, searchable: true
  end
end
```

### Disable for Specific Columns
Use `inline_editable: false` to disable inline editing for sensitive booleans:

```ruby
crud_config model: ProductPurchaseOrder do |c|
  c.column :parent_approved, label: "Parent Approved", boolean: true, inline_editable: false
  c.column :child_approved, label: "Child Approved", boolean: true, inline_editable: false
end
```

## How It Works

### 1. Controller Setup
The `Crud::Configurable` concern automatically injects:
- `patch_path` — lambda returning the PATCH URL for each record
- `can_update_proc` — callable that checks Pundit policy for each record

```ruby
index_component_args(
  patch_path: method(:resource_path),  # => /core/tenants/1
  can_update_proc: can_update_proc_for_inline_edits  # => true/false based on policy
)
```

### 2. Component Rendering
`Crud::TableComponent` checks each boolean column:
- If `inline_editable: true` → renders `Crud::InlineSwitchComponent` with Turbo frame
- If `inline_editable: false` → renders static badge (existing behavior)

```erb
<%= render Crud::InlineSwitchComponent.new(
  record: record,
  attribute_name: :is_active,
  value: record.is_active,
  patch_path: "/core/tenants/1",
  can_update: true
) %>
```

### 3. Stimulus Controller
The `inline_toggle_controller.js` Stimulus controller:
- Listens for `change` events on checkbox inputs
- Sends PATCH request with new value
- Updates UI optimistically (toggles switch immediately)
- Rolls back on error with toast notification

```js
// Sends: PATCH /core/tenants/1
// Body: { is_active: false }
// Response: turbo-stream with updated cell
```

### 4. Server Response
The controller's `update` action responds with Turbo Streams:

```ruby
def update
  set_resource
  if @record.update(resource_params)
    respond_to do |format|
      format.turbo_stream { render_inline_switch_response(@record) }
      format.html { redirect_to resources_path, notice: '...' }
    end
  end
end
```

Response includes the updated `Crud::InlineSwitchComponent` wrapped in a `<turbo-stream>` replace action.

## Error Handling

### 403 Forbidden
User doesn't have update permission:
```
Toast: "Not authorized to update this field"
UI: Switch rolls back to original value
```

### 422 Unprocessable Entity
Validation failed:
```
Response includes error message
Toast: "Validation failed: [error message]"
UI: Switch rolls back
```

### 409 Conflict
Record was modified by another user:
```
Toast: "Record was modified by another user. Please refresh the page."
UI: Switch rolls back
```

### Network Error
```
Toast: "Failed to update"
UI: Switch rolls back
```

## Authorization

### How Permissions Are Checked

#### In the View (HTML Layer)
The switch is disabled if user lacks `update?` permission:

```erb
<input 
  <%= disabled? ? 'disabled' : '' %>
  data-inline-toggle-can-update="<%= can_update %>"
>
```

Pundit policy is evaluated using `authorize record, :update?`:

```ruby
# app/policies/tenant_policy.rb
def update?
  user.core? || user == record.tenant_user
end
```

#### On the Server (Request Layer)
The controller's `update` action respects Pundit:

```ruby
def update
  set_resource
  authorize @record, :update?  # Raises Pundit::NotAuthorizedError if denied
  # ... proceed with update
end
```

This is a **defense-in-depth** approach:
1. **HTML layer** prevents clicks (UX improvement)
2. **Server layer** validates authorization (security)

## Examples

### Example 1: Basic Boolean Column
```ruby
# app/controllers/core/tenants_controller.rb
crud_config model: Tenant do |c|
  c.column :is_active, label: "Active", boolean: true  # Inline editable by default
end
```

Result: Clicking the switch in the index table toggles `is_active` inline.

### Example 2: Disable for Sensitive Column
```ruby
# app/controllers/core/product_purchase_orders_controller.rb
crud_config model: ProductPurchaseOrder do |c|
  c.column :parent_approved, label: "Parent Approved", boolean: true, inline_editable: false
  c.column :child_approved, label: "Child Approved", boolean: true, inline_editable: false
end
```

Result: These columns render as static badges (no inline editing).

### Example 3: Custom Update Policy
```ruby
# app/policies/tenant_policy.rb
def update?
  # Only admins can toggle is_active
  user.admin?
end
```

Result: Switches are disabled for non-admin users.

## Styling

The inline switch component uses Bootstrap styling:
- **Switch**: Styled toggle with smooth animation
- **Badge**: Shows current value ("Yes" / "No") with icon
- **Disabled**: Reduced opacity, different colors

Custom styles in: `app/assets/stylesheets/components/inline-switch.scss`

## Testing

### Component Tests
```ruby
# spec/components/crud/inline_switch_component_spec.rb
describe Crud::InlineSwitchComponent, type: :component do
  it 'renders switch with correct attributes' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/1",
      can_update: true
    )
    render_inline(component)
    expect(rendered_component).to have_css('[data-controller="inline-toggle"]')
  end
end
```

### Integration Tests
```ruby
# spec/features/crud/inline_switch_spec.rb
feature 'Inline switch editing', js: true do
  scenario 'User can toggle value inline' do
    visit core_tenants_path
    find('input[data-inline-toggle-target="input"]').click
    wait_for_ajax
    expect(find('input[data-inline-toggle-target="input"]')).not_to be_checked
  end
end
```

### Request Tests
```ruby
# spec/requests/crud/inline_update_spec.rb
describe 'PATCH update with turbo_stream' do
  it 'responds with turbo_stream format' do
    patch core_tenant_path(tenant),
          params: { tenant: { is_active: false } },
          headers: { 'Accept' => 'text/vnd.turbo-stream.html' }
    expect(response.content_type).to match(/turbo-stream/)
  end
end
```

## Browser Compatibility
- Chrome/Edge: ✅ Full support
- Firefox: ✅ Full support
- Safari: ✅ Full support
- IE11: ⚠️ Requires polyfills (Stimulus/Turbo)

## Performance Notes
- Each toggle sends a single PATCH request
- Responses are streamed via Turbo (single cell replacement)
- No page reloads — minimal network overhead
- Optimistic UI provides instant feedback

## Future Enhancements
1. **Bulk Operations**: Toggle multiple values at once
2. **Enum Fields**: Extend to other field types (select, enum)
3. **Audit Trail**: Enhanced PaperTrail tracking
4. **WebSocket**: Real-time sync across users
5. **Hotkeys**: Keyboard shortcuts for power users

---

For questions or bugs, refer to `docs/CRUD_ARCHITECTURE.md` or the test suite.
