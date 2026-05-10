# Phase 3 Implementation Plan - Updated with Stock Transfer Pattern

## 🎯 Stock Transfer Pattern (CRITICAL)

### How Stock Transfers Work:

**DO NOT move or update location on existing stock records!**

Instead:
1. **Decrease quantity** from source location stock records (FIFO)
2. **Create NEW stock records** at destination location
3. **Inherit batch/expiry** from source to destination
4. **Create movement records** for both OUT and IN

### Example Flow:

```ruby
# Before Transfer
Source (StockPoint #1):
  Stock #1: Product A, Batch "B123", Qty: 100, Expiry: 2026-12-31
  Stock #2: Product A, Batch "B456", Qty: 50, Expiry: 2027-01-15

# Transfer 120 units of Product A to User #5
# FIFO picks oldest batch first

# After Transfer
Source (StockPoint #1):
  Stock #1: Product A, Batch "B123", Qty: 0   ← Decreased (can be deleted if 0)
  Stock #2: Product A, Batch "B456", Qty: 30  ← Decreased

Destination (User #5):
  Stock #3: Product A, Batch "B123", Qty: 100, Expiry: 2026-12-31 ← NEW, inherited
  Stock #4: Product A, Batch "B456", Qty: 20, Expiry: 2027-01-15  ← NEW, inherited

Stock Movements:
  Movement #1: Stock #1 (StockPoint #1), -100, OUT, "Transfer to User #5"
  Movement #2: Stock #2 (StockPoint #1), -20, OUT, "Transfer to User #5"
  Movement #3: Stock #3 (User #5), +100, IN, "Transfer from StockPoint #1"
  Movement #4: Stock #4 (User #5), +20, IN, "Transfer from StockPoint #1"
```

---

## 📋 Phase 3 Tasks

### Task 1: Add Polymorphic Location to Stock Model ✅

**Migration:**
```ruby
class AddPolymorphicLocationToStocks < ActiveRecord::Migration[8.1]
  def change
    # Add polymorphic location columns
    add_column :stocks, :location_type, :string
    add_column :stocks, :location_id, :bigint
    add_index :stocks, [:location_type, :location_id]
    add_index :stocks, [:location_type, :location_id, :item_type, :item_id], 
              name: 'index_stocks_on_location_and_item'
    
    # Migrate existing data from stock_point_id to polymorphic location
    reversible do |dir|
      dir.up do
        execute <<-SQL
          UPDATE stocks 
          SET location_type = 'StockPoint', 
              location_id = stock_point_id 
          WHERE stock_point_id IS NOT NULL
        SQL
      end
      
      dir.down do
        execute <<-SQL
          UPDATE stocks 
          SET stock_point_id = location_id 
          WHERE location_type = 'StockPoint'
        SQL
      end
    end
    
    # Drop the old stock_point_id column
    remove_column :stocks, :stock_point_id, :bigint
  end
end
```

**Model Update:**
```ruby
class Stock < ApplicationRecord
  belongs_to :location, polymorphic: true
  
  # Backward compatibility
  belongs_to :stock_point, optional: true
  
  # Scopes
  scope :at_stock_point, -> { where(location_type: 'StockPoint') }
  scope :in_sales_carry, -> { where(location_type: 'User') }
  scope :at_location, ->(location) { 
    where(location_type: location.class.name, location_id: location.id) 
  }
  
  # Helpers
  def at_stock_point?
    location_type == 'StockPoint'
  end
  
  def in_sales_carry?
    location_type == 'User'
  end
end
```

---

### Task 2: Create Transfer Service (CRITICAL)

**File:** `app/services/stocks/transfer_service.rb`

**Pattern:**
```ruby
module Stocks
  class TransferService < ApplicationService
    option :product
    option :quantity
    option :from_location  # StockPoint or User instance
    option :to_location    # StockPoint or User instance
    option :tenant
    option :notes, default: -> { nil }
    option :initiated_by, optional: true  # User who initiated transfer
    
    def call
      ActiveRecord::Base.transaction do
        # Step 1: Reduce stock at source (FIFO) - returns array of stocks reduced
        reduced_stocks = reduce_source_stock
        
        # Step 2: For each batch reduced, create new stock at destination
        created_stocks = create_destination_stocks(reduced_stocks)
        
        # Return transfer details
        {
          success: true,
          from: from_location,
          to: to_location,
          product: product,
          total_quantity: quantity,
          batches_transferred: reduced_stocks.size,
          source_stocks_reduced: reduced_stocks,
          destination_stocks_created: created_stocks
        }
      end
    rescue => e
      {
        success: false,
        error: e.message
      }
    end
    
    private
    
    def reduce_source_stock
      # Use existing ProductStockOutService
      # It handles FIFO, returns array of stock records that were reduced
      service = Stocks::ProductStockOutService.new(
        item: product,
        stock_point: source_stock_point,
        tenant: tenant,
        quantity: quantity,
        reason: :transfer,
        notes: "Transfer to #{to_location.class.name} ##{to_location.id}"
      )
      
      service.call  # Returns array of stocks that were reduced
    end
    
    def source_stock_point
      # If from_location is User, we need to handle differently
      # For now, assuming StockPoint source
      from_location.is_a?(StockPoint) ? from_location : nil
    end
    
    def create_destination_stocks(reduced_stocks)
      created = []
      
      # For each batch that was reduced, create new stock at destination
      reduced_stocks.each_with_index do |source_stock, index|
        # Calculate how much was actually taken from this stock
        qty_transferred = calculate_transferred_quantity(source_stock, index)
        
        # Create new stock record at destination with same batch/expiry
        new_stock = create_stock_at_destination(
          batch_number: source_stock.batch_number,
          expired_date: source_stock.expired_date,
          quantity: qty_transferred,
          value_per_unit: source_stock.value / (source_stock.quantity + qty_transferred)
        )
        
        created << new_stock
      end
      
      created
    end
    
    def calculate_transferred_quantity(source_stock, index)
      # Logic to determine how much was taken from this specific stock record
      # Based on FIFO and remaining quantity
      # This needs to track the reduction made by StockOutService
    end
    
    def create_stock_at_destination(batch_number:, expired_date:, quantity:, value_per_unit:)
      # Find or create stock at destination with same batch
      stock = Stock.find_or_initialize_by(
        item: product,
        location_type: to_location.class.name,
        location_id: to_location.id,
        tenant: tenant,
        batch_number: batch_number,
        expired_date: expired_date
      )
      
      if stock.new_record?
        stock.initial_quantity = quantity
        stock.quantity = quantity
        stock.value = value_per_unit * quantity
      else
        stock.quantity += quantity
        stock.value += value_per_unit * quantity
      end
      
      stock.save!
      
      # Create movement record for IN
      create_in_movement(stock, quantity)
      
      stock
    end
    
    def create_in_movement(stock, quantity)
      ProductStockMovement.create!(
        stock: stock,
        quantity_change: quantity,
        reason: :transfer,
        notes: "Transfer from #{from_location.class.name} ##{from_location.id}",
        from: from_location,
        to: to_location
      )
    end
  end
end
```

**BETTER APPROACH - Track Reductions:**

Actually, we need to modify the approach since `StockOutService` doesn't return details of what was reduced. We should:

1. Query stocks ourselves with FIFO logic
2. Manually reduce each stock
3. Create corresponding stock at destination
4. Create movements for both

---

### Task 3: Update StockOutService to Return Reduction Details

**Option A:** Modify existing service to return detailed reduction info
**Option B:** Build transfer service independently with same FIFO logic

Let's go with **Option B** to avoid breaking existing code.

---

### Task 4: API Controller for Stock Loading

**File:** `app/controllers/api/v1/stock_transfers_controller.rb`

```ruby
module Api::V1
  class StockTransfersController < BaseController
    before_action :authenticate_user!
    
    # POST /api/v1/stock_transfers/load_carry
    def load_carry
      authorize_sales_delivery!
      validate_unlock_token!
      
      results = []
      errors = []
      
      transfer_params[:items].each do |item_params|
        result = transfer_item(item_params)
        
        if result[:success]
          results << result
        else
          errors << result
        end
      end
      
      if errors.empty?
        render json: {
          success: true,
          message: "Successfully loaded #{results.size} items",
          transfers: results
        }, status: :ok
      else
        render json: {
          success: false,
          message: "Some transfers failed",
          successful: results,
          failed: errors
        }, status: :unprocessable_entity
      end
    end
    
    private
    
    def transfer_item(item_params)
      product = Product.find(item_params[:product_id])
      
      Stocks::TransferService.call(
        product: product,
        quantity: item_params[:quantity],
        from_location: stock_point,
        to_location: current_user,
        tenant: current_user.tenant,
        initiated_by: current_user
      )
    end
    
    def stock_point
      @stock_point ||= StockPoint.find(transfer_params[:stock_point_id])
    end
    
    def validate_unlock_token!
      # Use existing validation service from Phase 1
      service = Locations::ValidationService.new(
        user: current_user,
        unlock_token: transfer_params[:unlock_token],
        location: stock_point
      )
      
      result = service.call
      
      unless result[:valid]
        render json: { error: result[:message] }, status: :forbidden
        return false
      end
    end
    
    def authorize_sales_delivery!
      unless current_user.is_a?(SalesDelivery)
        render json: { error: "Only Sales Delivery can load stock" }, status: :forbidden
      end
    end
    
    def transfer_params
      params.require(:stock_transfer).permit(
        :stock_point_id,
        :unlock_token,
        items: [:product_id, :quantity]
      )
    end
  end
end
```

---

### Task 5: Routes

```ruby
namespace :api do
  namespace :v1 do
    resources :stock_transfers, only: [] do
      collection do
        post :load_carry
      end
    end
  end
end
```

---

### Task 6: Comprehensive Specs

**Model Specs:**
- Polymorphic location associations
- Scopes (at_stock_point, in_sales_carry)
- Helpers (at_stock_point?, in_sales_carry?)

**Service Specs:**
- Transfer between stock points
- Transfer from stock point to user (sales carry)
- Transfer from user to outlet
- FIFO compliance
- Batch inheritance
- Insufficient stock error
- Transaction rollback on error

**API Specs (rswag):**
- Successful stock loading
- Invalid unlock token
- Insufficient stock
- Non-sales-delivery user
- Multiple items transfer

---

## 📊 Success Metrics

✅ Migration runs cleanly
✅ Existing data migrated to polymorphic
✅ Transfer service handles all scenarios
✅ FIFO maintained
✅ Batches preserved
✅ API secured and documented
✅ 20+ tests passing

---

## 🚀 Implementation Order

1. ✅ Create migration (polymorphic location)
2. ✅ Update Stock model
3. ✅ Run migration & verify data
4. ✅ Build TransferService (CORE)
5. ✅ Add specs for TransferService
6. ✅ Build API controller
7. ✅ Add API specs (rswag)
8. ✅ Integration testing
9. ✅ Documentation

**Ready to start with the migration!** 🎯
