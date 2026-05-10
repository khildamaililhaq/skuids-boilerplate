require 'rails_helper'

begin
  puts "Creating tenant..."
  tenant = FactoryBot.create(:tenant)
  puts "Creating product with tenant..."
  product = FactoryBot.create(:product, tenant: tenant)
  puts "Product created: #{product.id}"

  if ProductTenant.where(product: product, tenant: tenant).exists?
    puts "ProductTenant association created successfully."
  else
    puts "ProductTenant association missing!"
  end
rescue => e
  puts "Error: #{e.message}"
  puts e.backtrace.first(5)
end
