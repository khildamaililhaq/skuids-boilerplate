FactoryBot.define do
  factory :core_user do
    sequence(:email) { |n| "coreuser#{n}@example.com" }
    password { "password123" }
    name { "Core User" }
    sequence(:username) { |n| "coreuser#{n}" }
    sequence(:phone_number) { |n| "0812345#{n.to_s.rjust(4, '0')}" }
    address { "Jl. Jendral Sudirman No. 1" }

    trait :super_admin do
      after(:create) { |u| u.assign_role("SuperAdmin") }
    end

    trait :admin do
      after(:create) { |u| u.assign_role("Admin") }
    end

    trait :staff do
      after(:create) { |u| u.assign_role("Staff") }
    end
  end
end
