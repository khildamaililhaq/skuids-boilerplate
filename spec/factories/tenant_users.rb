FactoryBot.define do
  factory :tenant_user do
    sequence(:email) { |n| "tenantuser\\#{n}@example.com" }
    sequence(:name) { |n| "Tenant User #{n}" }
    sequence(:username) { |n| "tenantuser#{n}" }
    sequence(:phone_number) { |n| "555-000#{n % 10000}" }
    address { Faker::Address.full_address }
    password { "password123" }
    password_confirmation { "password123" }
    association :tenant

    trait :admin do
      after(:create) do |user|
        user.assign_tenant_role('Admin', user.tenant)
      end
    end

    trait :manager do
      after(:create) do |user|
        user.assign_tenant_role('Manager', user.tenant)
      end
    end

    trait :staff do
      after(:create) do |user|
        user.assign_tenant_role('Staff', user.tenant)
      end
    end

    trait :super_admin do
      after(:create) do |user|
        user.assign_tenant_role('SuperAdmin', user.tenant)
      end
    end
  end
end
