FactoryBot.define do
  factory :notification do
    message { "Test notification message" }
    association :user, factory: :core_user

    trait :read do
      read_at { Time.current }
    end

    trait :unread do
      read_at { nil }
    end
  end
end
