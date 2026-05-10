FactoryBot.define do
  factory :sales_maintain do
    sequence(:email) { |n| "salesmaintain#{n}@example.com" }
    sequence(:name)  { |n| "Sales Maintain #{n}" }
    sequence(:username) { |n| "salesmaintain#{n}" }
    sequence(:phone_number) { |n| "555-100#{n % 10000}" }
    address { "Test Address" }
    password { "password123" }
    password_confirmation { "password123" }
    association :tenant

    trait :with_areas do
      after(:create) do |user|
        area = create(:area, tenant: user.tenant)
        create(:sales_maintain_area, user: user, area: area)
      end
    end
  end
end
