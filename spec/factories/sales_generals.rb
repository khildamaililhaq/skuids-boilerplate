FactoryBot.define do
  factory :sales_general do
    sequence(:email) { |n| "salesgeneral#{n}@example.com" }
    sequence(:name)  { |n| "Sales General #{n}" }
    sequence(:username) { |n| "salesgeneral#{n}" }
    sequence(:phone_number) { |n| "555-400#{n % 10000}" }
    address { "Test Address" }
    password { "password123" }
    password_confirmation { "password123" }
    association :tenant
  end
end
