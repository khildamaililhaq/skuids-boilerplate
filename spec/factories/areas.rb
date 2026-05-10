FactoryBot.define do
  factory :area do
    sequence(:name) { |n| "Area #{n}" }
    description { "Test area description" }
    association :tenant
  end
end
