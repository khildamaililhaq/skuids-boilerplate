FactoryBot.define do
  factory :sales_delivery do
    sequence(:email) { |n| "salesdelivery#{n}@example.com" }
    sequence(:name)  { |n| "Sales Delivery #{n}" }
    sequence(:username) { |n| "salesdelivery#{n}" }
    sequence(:phone_number) { |n| "555-200#{n % 10000}" }
    address { "Test Address" }
    password { "password123" }
    password_confirmation { "password123" }
    association :tenant
    association :area
  end
end
