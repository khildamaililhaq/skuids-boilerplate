FactoryBot.define do
  factory :tenant do
    sequence(:name) { |n| "Tenant #{n}" }
    level { "HJ Own" }

    trait :hj_own do
      level { "HJ Own" }
    end

    trait :licensed do
      level { "Licensed" }
    end

    trait :distributor do
      level { "Distributor" }
    end

    trait :with_areas do
      after(:create) do |tenant|
        create_list(:area, 3, tenant: tenant)
      end
    end

    trait :with_users do
      after(:create) do |tenant|
        create_list(:tenant_user, 5, tenant: tenant)
      end
    end
  end
end
