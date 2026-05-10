# Phase 3 Review: Sales Delivery & Stock Management

## 🎯 Phase 3 Objectives

Enable Sales Delivery personnel to manage their inventory and deliver products to outlets, with full stock tracking and FIFO compliance.

---

## 📋 What We'll Build in Phase 3

### 3.1. Stock Model Refactoring ⚙️

**Current State:**
- Stock records track products at stock points
- No support for sales carry (sales personnel carrying inventory)

**What We'll Add:**
```ruby
# Migration
add_column :stocks, :location_type, :string
add_column :stocks, :location_id, :bigint
add_index :stocks, [:location_type, :location_id]
```

**New Capability:**
- ✅ Polymorphic location: Stock can belong to `StockPoint` OR `User` (sales carry)
- ✅ Track where products are at all times (warehouse, in transit, or with sales)
- ✅ Full visibility of inventory distribution

**Model Changes:**
```ruby
class Stock < ApplicationRecord
  belongs_to :location, polymorphic: true  # StockPoint or User
  # ... existing code
end
```

---

### 3.2. Core Stock Transfer Service 🔄

**Purpose:** Unified service for moving stock between any locations

**What We'll Build:**
```
Stocks::TransferService
├── Inputs: item, quantity, from_location, to_location, tenant
├── Uses existing FIFO services (ProductStockOutService, ProductStockInService)
├── Maintains batch numbers & expiry dates
└── Creates audit trail (StockMovement records)
```

**Business Rules:**
1. ✅ **FIFO Compliance** - Uses existing `ProductStockOutService` (already FIFO-compliant)
2. ✅ **Batch Tracking** - Preserves batch_number and expired_date from source
3. ✅ **Transaction Safety** - All-or-nothing transfers
4. ✅ **Audit Trail** - Creates StockMovement for both OUT and IN

**Transfer Scenarios:**
- Stock Point → Sales Carry (loading inventory)
- Sales Carry → Outlet (delivery)
- Stock Point → Stock Point (warehouse transfers)
- Sales Carry → Stock Point (returns)

---

### 3.3. API for Stock Loading (Self-Serve) 📦

**Endpoint:** `POST /api/v1/stock_transfers/load_carry`

**Purpose:** Sales Delivery can load stock from warehouse to their sales carry

**Authentication:** 
- Requires valid JWT (user logged in)
- Requires `unlock_token` for source StockPoint (QR scan like outlets)

**Request Example:**
```json
{
  "stock_point_id": 1,
  "unlock_token": "abc123...",
  "items": [
    { "product_id": 101, "quantity": 50 },
    { "product_id": 102, "quantity": 30 }
  ]
}
```

**Response:**
```json
{
  "success": true,
  "message": "Successfully loaded 2 items to sales carry",
  "transfers": [
    {
      "product_id": 101,
      "product_name": "Green Tea 500ml",
      "quantity": 50,
      "from": "Warehouse A",
      "to": "Sales User #123"
    }
  ]
}
```

**Validations:**
- ✅ Stock point exists and belongs to user's tenant
- ✅ Valid unlock_token (QR verification)
- ✅ Sufficient stock available at stock point
- ✅ Products belong to tenant
- ✅ User is SalesDelivery type

---

## 🏗️ Implementation Tasks Breakdown

### Task 1: Database Migration
```ruby
# db/migrate/xxx_add_polymorphic_location_to_stocks.rb
class AddPolymorphicLocationToStocks < ActiveRecord::Migration[8.0]
  def change
    add_column :stocks, :location_type, :string
    add_column :stocks, :location_id, :bigint
    add_index :stocks, [:location_type, :location_id]
    
    # Migrate existing data (stock_point_id → polymorphic)
    reversible do |dir|
      dir.up do
        # Move existing stock_point_id to polymorphic
        execute <<-SQL
          UPDATE stocks 
          SET location_type = 'StockPoint', 
              location_id = stock_point_id 
          WHERE stock_point_id IS NOT NULL
        SQL
      end
    end
  end
end
```

### Task 2: Update Stock Model
```ruby
class Stock < ApplicationRecord
  belongs_to :location, polymorphic: true
  # Keep backward compatibility
  belongs_to :stock_point, optional: true  # deprecated
  
  # Scopes for different location types
  scope :at_stock_point, -> { where(location_type: 'StockPoint') }
  scope :in_sales_carry, -> { where(location_type: 'User') }
  
  # Helper methods
  def at_stock_point?
    location_type == 'StockPoint'
  end
  
  def in_sales_carry?
    location_type == 'User'
  end
end
```

### Task 3: Create Transfer Service
```ruby
module Stocks
  class TransferService < ApplicationService
    option :product
    option :quantity
    option :from_location  # StockPoint or User
    option :to_location    # StockPoint or User
    option :tenant
    option :notes, default: -> { nil }
    
    def call
      # Implementation with FIFO, batch tracking, audit trail
    end
  end
end
```

### Task 4: Create Stock Transfers Controller
```ruby
module Api::V1
  class StockTransfersController < BaseController
    # POST /api/v1/stock_transfers/load_carry
    def load_carry
      # Validate unlock_token
      # Iterate items
      # Call TransferService
      # Return results
    end
  end
end
```

### Task 5: Add Specs
- Stock model specs (polymorphic associations)
- TransferService specs (FIFO, batches, transactions)
- API specs (rswag format)
- Integration specs (full flow)

---

## 📊 Current System Context

### What Already Exists (Can Reuse):
✅ `Stocks::ProductStockOutService` - FIFO withdrawal logic
✅ `Stocks::ProductStockInService` - Stock addition logic
✅ `StockMovement` model - Audit trail
✅ QR unlock token validation (from Phase 1)
✅ Background jobs pattern (just implemented)

### What's New in Phase 3:
🆕 Polymorphic stock locations
🆕 Unified transfer service
🆕 Sales carry inventory tracking
🆕 Self-serve stock loading API

---

## 🎯 Success Criteria

Phase 3 will be complete when:

✅ **Database:**
- Stocks table supports polymorphic locations
- Existing data migrated successfully
- Indexes in place for performance

✅ **Services:**
- `Stocks::TransferService` handles all transfer scenarios
- FIFO compliance maintained
- Batch/expiry data preserved
- Transaction safety guaranteed

✅ **API:**
- Sales can load stock from warehouse (POST /load_carry)
- QR validation required for stock points
- Proper authorization checks
- Full rswag documentation

✅ **Testing:**
- 20+ tests covering transfer service
- API integration tests
- Edge cases (insufficient stock, invalid locations, etc.)
- All tests passing ✅

✅ **Business Impact:**
- Sales Delivery can track their inventory
- Warehouse knows what's in transit
- Full audit trail for stock movements
- Ready for delivery workflow (Phase 4)

---

## 🔗 Integration Points

### Connects With Phase 2:
- Uses Assignment tracking for delivery context
- Outlets approved by SM will receive deliveries

### Prepares for Phase 4:
- Stock at sales carry enables delivery fulfillment
- Transfer service will power delivery → outlet flow
- Receivables tracking for delivered products

---

## 📈 Estimated Scope

**Files to Create/Modify:**
- 1 migration (polymorphic location)
- 1 model update (Stock)
- 1 new service (TransferService)
- 1 new controller (StockTransfersController)
- 5+ spec files

**Estimated Tests:**
- ~8 service specs (transfer scenarios)
- ~6 model specs (polymorphic)
- ~6 API specs (load_carry endpoint)
- Total: ~20 new tests

**Dependencies:**
- Phase 1 ✅ (QR validation)
- Phase 2 ✅ (Assignments, outlets)
- Background jobs ✅ (just implemented)

---

## 🚀 Ready to Start?

We have:
- ✅ Clear requirements
- ✅ Existing services to build on
- ✅ Test patterns established
- ✅ Background jobs infrastructure
- ✅ Dry-initializer patterns

**Shall we proceed with Phase 3 implementation?** 🎯

The first step would be creating the migration for polymorphic stock locations.
