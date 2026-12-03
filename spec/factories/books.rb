FactoryBot.define do
  factory :book do
    sequence(:serial_number) { |n| format("%06d", n) }
    title { Faker::Book.title }
    author { Faker::Book.author }

    trait :discarded do
      discarded_at { 1.day.ago }
    end

    trait :borrowed do
      after(:create) { |book| create(:borrowing, book:) }
    end
  end
end
