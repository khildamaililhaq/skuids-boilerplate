# View Files: When Do You Need Them?

## TL;DR: **Most of the time, you DON'T need view files!**

With the new CRUD architecture, view files are **optional**. The controller automatically renders components.

## View Files Status

### ❌ **NOT NEEDED** (Auto-rendered by controller)
- `index.html.erb` - Auto-renders `Crud::IndexComponent`
- `show.html.erb` - Auto-renders `Crud::ShowComponent`  
- `new.html.erb` - Auto-renders `Crud::FormComponent`
- `edit.html.erb` - Auto-renders `Crud::FormComponent`

### ✅ **KEEP IF** you have custom layouts or special cases
- Tabbed interfaces (like tenant show with areas)
- Custom HTML beyond components
- Special layouts or wrappers
- Turbo Frame specific wrappers

## How It Works

### Without View Files (90% of cases)

**Controller:**
```ruby
class ProductsController < ApplicationController
  include Crud::ResourceController
  
  configure_resource Product do |config|
    config.column :name, :price
    config.sort :name, :price, :created_at
    config.search :name_cont
  end
  
  def fillable_columns
    {
      name: { type: :string, label: 'Name', placeholder: 'Product name' },
      price: { type: :number, label: 'Price', placeholder: '0.00' }
    }
  end
  
  private
  
  def resource_params
    params.require(:product).permit(:name, :price)
  end
  
  def resource_path(record)
    product_path(record)
  end
  
  def resources_path
    products_path
  end
end
```

**That's it! No view files needed.**

The controller automatically:
- ✅ Renders index with search, filter, sort, pagination
- ✅ Renders show with all fields
- ✅ Renders new/edit forms
- ✅ Handles Turbo Frame if in Turbo context

### With View Files (10% of cases)

**When you need custom rendering:**

```erb
<!-- app/views/products/index.html.erb -->
<turbo-frame id="main_content">
  <div class="custom-header">
    <h1>My Special Products Page</h1>
  </div>
  
  <%= render Crud::IndexComponent.new(
    **resource_config.index_component_args(
      records: @records,
      q: @q,
      paths: component_paths,
      current_sort: params[:sort],
      current_direction: params[:direction]
    )
  ) %>
</turbo-frame>
```

## Tenants Example

### Current State
```
app/views/core/tenants/
├── index.html.erb   ← CAN DELETE (has custom config, but not needed)
├── show.html.erb    ← KEEP (has tabs)
├── new.html.erb     ← CAN DELETE
└── edit.html.erb    ← CAN DELETE
```

### After Cleanup
```
app/views/core/tenants/
├── show.html.erb    ← Only this one needed for tabs
└── _tabbed_show.html.erb  ← Tab rendering partial
```

## Decision Tree

```
Do you need custom HTML beyond the component?
├─ NO → Delete the view file, controller auto-renders
└─ YES → Keep the view file
    ├─ Tabs? → Keep
    ├─ Special layout? → Keep
    ├─ Turbo Frame wrapper? → Usually not needed, controller handles it
    └─ Just customizing component args? → Delete view, customize in controller
```

## Migration Guide

### Step 1: Try Deleting Views
1. Delete `index.html.erb`
2. Delete `new.html.erb`  
3. Delete `edit.html.erb`
4. Test - does it still work? ✅

### Step 2: Check Show
1. Does `show.html.erb` have tabs? → Keep it
2. Is it just rendering `ShowComponent`? → Delete it

### Step 3: Customize in Controller
Instead of view customization:
```ruby
# Override methods in controller
def index_component_args
  super.merge(title: 'My Custom Title')
end

def fillable_columns
  # Define form fields here instead of in view
  {
    name: { type: :string, label: 'Product Name' }
  }
end
```

## Benefits

### Before (with view files)
```
Controller: 50 lines
Views: 4 files × 30 lines = 120 lines
Total: 170 lines
```

### After (without view files)
```
Controller: 30 lines
Views: 0-1 files
Total: 30-50 lines
```

**70% less code!**

## Summary

✅ **Use auto-rendering** for standard CRUD
✅ **Add views only** when you need custom HTML
✅ **Customize in controller** not in views
✅ **Keep it simple** - less code = less bugs

---

**Remember:** If you can delete it and it still works, delete it!
