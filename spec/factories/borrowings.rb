FactoryBot.define do
  factory :borrowing do
    book
    reader
    borrowed_at { Time.current }
    due_on { Borrowing.due_on_for(borrowed_at) }

    trait :returned do
      returned_at { borrowed_at + 1.week }
    end
  end
end
