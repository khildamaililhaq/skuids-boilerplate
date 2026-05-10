#!/usr/bin/env ruby
# frozen_string_literal: true

# Quick verification script for batch inheritance implementation
# Run with: rails runner script/verify_batch_inheritance.rb

puts "=" * 80
puts "BATCH INHERITANCE VERIFICATION SCRIPT"
puts "=" * 80
puts

# Check 1: Database schema
puts "1. Checking database schema..."
if ActiveRecord::Base.connection.column_exists?(:orders, :metadata)
  puts "   ✅ orders.metadata column exists"

  column = ActiveRecord::Base.connection.columns(:orders).find { |c| c.name == "metadata" }
  puts "   ✅ Column type: #{column.sql_type}"
  puts "   ✅ Default: #{column.default}"
else
  puts "   ❌ orders.metadata column NOT found"
  exit 1
end
puts

# Check 2: Index
puts "2. Checking GIN index..."
indexes = ActiveRecord::Base.connection.indexes(:orders)
metadata_index = indexes.find { |idx| idx.columns.include?("metadata") }
if metadata_index
  puts "   ✅ GIN index exists: #{metadata_index.name}"
  puts "   ✅ Using: #{metadata_index.using}"
else
  puts "   ⚠️  No index on metadata column"
end
puts

# Check 3: Model configuration
puts "3. Checking Order model..."
order = Order.new
if order.respond_to?(:metadata)
  puts "   ✅ Order#metadata accessor exists"
  puts "   ✅ Default value: #{order.metadata.inspect}"
else
  puts "   ❌ Order#metadata not accessible"
  exit 1
end
puts

# Check 4: Service existence
puts "4. Checking service files..."
services = [
  "app/services/stocks/stock_out_service.rb",
  "app/services/product_purchase_orders/mark_pack_service.rb",
  "app/services/product_purchase_orders/mark_delivered_service.rb",
  "app/services/move_orders/proceed_service.rb",
  "app/services/move_orders/deliver_service.rb"
]

services.each do |service_path|
  if File.exist?(service_path)
    puts "   ✅ #{service_path}"
  else
    puts "   ❌ #{service_path} NOT FOUND"
  end
end
puts

# Check 5: Spec files
puts "5. Checking spec files..."
specs = [
  "spec/services/product_purchase_orders/mark_delivered_service_spec.rb",
  "spec/services/move_orders/batch_inheritance_workflow_spec.rb"
]

specs.each do |spec_path|
  if File.exist?(spec_path)
    puts "   ✅ #{spec_path}"
  else
    puts "   ❌ #{spec_path} NOT FOUND"
  end
end
puts

# Check 6: Service classes loaded
puts "6. Checking service classes..."
begin
  Stocks::StockOutService
  puts "   ✅ Stocks::StockOutService"
rescue NameError
  puts "   ❌ Stocks::StockOutService not loaded"
end

begin
  ProductPurchaseOrders::MarkPackService
  puts "   ✅ ProductPurchaseOrders::MarkPackService"
rescue NameError
  puts "   ❌ ProductPurchaseOrders::MarkPackService not loaded"
end

begin
  ProductPurchaseOrders::MarkDeliveredService
  puts "   ✅ ProductPurchaseOrders::MarkDeliveredService"
rescue NameError
  puts "   ❌ ProductPurchaseOrders::MarkDeliveredService not loaded"
end

begin
  MoveOrders::ProceedService
  puts "   ✅ MoveOrders::ProceedService"
rescue NameError
  puts "   ❌ MoveOrders::ProceedService not loaded"
end

begin
  MoveOrders::DeliverService
  puts "   ✅ MoveOrders::DeliverService"
rescue NameError
  puts "   ❌ MoveOrders::DeliverService not loaded"
end
puts

puts "=" * 80
puts "VERIFICATION COMPLETE!"
puts "=" * 80
puts
puts "Next steps:"
puts "1. Run specs: bundle exec rspec spec/services/product_purchase_orders/mark_delivered_service_spec.rb"
puts "2. Run specs: bundle exec rspec spec/services/move_orders/batch_inheritance_workflow_spec.rb"
puts "3. Test in development environment"
puts
