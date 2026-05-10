# Product Pricelist System Design - Phase 4 Preparation

## Overview

ProductPricelist system manages pricing across three tiers:

1. **Product Model** - Core-recommended pricing (reference point only)
2. **TenantProductPrice** - Actual tenant selling price (tenant-to-tenant/distributor)
3. **DefaultOutletProductPrice** - Default outlet pricing template per tenant
4. **ProductOutletPrice** - Actual per-outlet pricing

**Material Pricing:** Fixed by Core via MaterialPricelistItem (non-negotiable for Licensed/Franchise)

---

## Data Models

### 1. Product Model (Extended)

**New Columns to Add:**
```ruby
add_column :products, :floor_price, :decimal, precision: 15, scale: 2
add_column :products, :base_price, :decimal, precision: 15, scale: 2
add_column :products, :outlet_floor_price, :decimal, precision: 15, scale: 2
add_column :products, :outlet_base_price, :decimal, precision: 15, scale: 2
```

**Purpose:** Store Core-recommended pricing as reference. Used as initial template when creating TenantProductPrice and DefaultOutletProductPrice.

**Business Rules:**
- Managed by Core (HQ staff) via Core View
- Used as defaults when new products are assigned to tenants
- Changed values trigger alerts but do NOT affect existing pricing
- All prices must be > 0

---

### 2. TenantProductPrice

**Purpose:** Store actual selling price for each tenant. Used when tenant purchases products.

**Table Structure:**
```ruby
create_table :tenant_product_prices do |t|
  t.bigint :tenant_id, null: false
  t.bigint :product_id, null: false
  t.decimal :price, precision: 15, scale: 2, null: false
  t.boolean :is_active, default: false
  t.timestamps
  
  t.index [:tenant_id, :product_id], unique: true
  t.foreign_key :tenants
  t.foreign_key :products
end
```

**Auto-Generation:**
- Created when: new product_tenant created OR new tenant created based on product_tenant
- **Initial value:** `price = Product.base_price`, `is_active = false`
- Must be explicitly activated before used in ProductPurchaseOrder

**Business Rules:**
- Alert (warning only) if price < Product.floor_price
- Until is_active = true: ProductPurchaseOrder uses Product.base_price directly

---

### 3. DefaultOutletProductPrice

**Purpose:** Default outlet pricing template for each tenant.

**Table Structure:**
```ruby
create_table :default_outlet_product_prices do |t|
  t.bigint :tenant_id, null: false
  t.bigint :product_id, null: false
  t.decimal :base_price, precision: 15, scale: 2, null: false
  t.decimal :floor_price, precision: 15, scale: 2, null: false
  t.timestamps
  
  t.index [:tenant_id, :product_id], unique: true
  t.foreign_key :tenants
  t.foreign_key :products
end
```

**Auto-Generation:**
- Created when: ProductTenant assigned OR new tenant created
- **Initial values:**
  - `base_price = Product.outlet_base_price`
  - `floor_price = Product.outlet_floor_price`

**Business Rules:**
- floor_price is hard constraint for outlet orders
- Tenant can modify both values via Tenant View
- When floor_price increases: alert SM to renegotiate if existing outlet prices are lower

---

### 4. ProductOutletPrice

**Purpose:** Actual per-outlet pricing. Hard constraint for order placement.

**Table Structure:**
```ruby
create_table :product_outlet_prices do |t|
  t.bigint :outlet_id, null: false
  t.bigint :product_id, null: false
  t.bigint :tenant_id, null: false
  t.decimal :price, precision: 15, scale: 2, null: false
  t.timestamps
  
  t.index [:outlet_id, :product_id], unique: true
  t.index [:tenant_id, :product_id]
  t.foreign_key :outlets
  t.foreign_key :products
  t.foreign_key :tenants
end
```

**Auto-Generation:**
- Created when: ProductTenant assigned to outlet OR new outlet created
- **Initial value:** `price = DefaultOutletProductPrice.base_price`

**Business Rules:**
- Hard constraint: price >= DefaultOutletProductPrice.floor_price (cannot violate)
- SM can update price upward for negotiations
- Used in OrderItem validation

---

### 5. MaterialPricelistItem

**Purpose:** Fixed material pricing from Core (non-negotiable).

**Table Structure:**
```ruby
create_table :material_pricelist_items do |t|
  t.bigint :material_id, null: false
  t.decimal :purchase_price, precision: 15, scale: 2, null: false
  t.timestamps
  
  t.index [:material_id], unique: true
  t.foreign_key :materials
end
```

**Business Rules:**
- One fixed price per material
- Applied automatically on ProductPurchaseOrder creation
- Non-negotiable

---

## Workflows

### Workflow 1: New Outlet Creation
```
1. Outlet created
2. Auto-create ProductOutletPrice for each product assigned to outlet's tenant
3. Initial price = DefaultOutletProductPrice.base_price
```

### Workflow 2: Tenant Updates DefaultOutletProductPrice Floor
```
1. Tenant updates floor_price (e.g., 1000 → 1200)
2. For each outlet with ProductOutletPrice.price < 1200:
   - Alert SM to renegotiate
   - SM must manually update or keep old price
3. For outlets with ProductOutletPrice.price >= 1200:
   - Auto-update floor_price
```

### Workflow 3: SM Places Order to Outlet
```
1. SM creates OrderItem with price
2. Validation: OrderItem.price >= ProductOutletPrice.price
   - YES: Allow
   - NO: Reject (hard constraint violation)
```

### Workflow 4: Tenant Activates TenantProductPrice
```
1. Tenant updates TenantProductPrice.price and sets is_active: true
2. Alert if price < Product.floor_price (warning only)
3. Now used in ProductPurchaseOrder instead of Product.base_price
```

---

## Core View Features
- CRUD for Product pricing columns
- CRUD for MaterialPricelistItem
- View tenants with prices below recommended (alerts)

---

## Tenant View Features
- Manage TenantProductPrice (activate/edit)
- Manage DefaultOutletProductPrice (set defaults)
- Manage ProductOutletPrice (renegotiate individual outlets)

---

## Implementation Checklist
- [ ] Add 4 columns to Product
- [ ] Create TenantProductPrice model
- [ ] Create DefaultOutletProductPrice model
- [ ] Create ProductOutletPrice model
- [ ] Create MaterialPricelistItem model
- [ ] Add auto-generation callbacks
- [ ] Create validation services
- [ ] Add Core & Tenant View CRUD interfaces
- [ ] Update API endpoints
- [ ] Document in SALES_WORKFLOW_IMPLEMENTATION_PLAN.md
