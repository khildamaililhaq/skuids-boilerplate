FactoryBot.define do
  factory :user do
    name { Faker::Name.name }
    sequence(:username) { |n| "#{Faker::Internet.username(specifier: 5..10)}#{n}" }
    sequence(:email) { |n| "user#{n}@#{Faker::Internet.domain_name}" }
    address { Faker::Address.full_address }
    sequence(:phone_number) { |n| "#{Faker::PhoneNumber.cell_phone}#{n}" }
    password { "password123" }
    password_confirmation { "password123" }
    trait :with_tenant do
      tenant
    end
  end
end
