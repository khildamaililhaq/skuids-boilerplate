FactoryBot.define do
  factory :sales_acquisition do
    sequence(:email) { |n| "salesacquisition#{n}@example.com" }
    sequence(:name)  { |n| "Sales Acquisition #{n}" }
    sequence(:username) { |n| "salesacquisition#{n}" }
    sequence(:phone_number) { |n| "555-300#{n % 10000}" }
    address { "Test Address" }
    password { "password123" }
    password_confirmation { "password123" }
    association :tenant
  end
end
