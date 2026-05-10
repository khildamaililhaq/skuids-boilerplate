FactoryBot.define do
  factory :sales_maintain_area do
    association :user, factory: :sales_maintain
    association :area
  end
end
