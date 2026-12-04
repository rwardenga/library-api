RSpec.describe "db/seeds.rb", type: :task do
  def seed = expect { load Rails.root.join("db/seeds.rb") }.to output(/Seeded/).to_stdout

  it "is idempotent" do
    seed
    expect { seed }.not_to change { [ Reader.count, Book.count, Borrowing.count ] }
  end

  it "seeds borrowings that trigger both reminders today" do
    seed

    expect(Borrowings::SendReminders.call).to eq(due_soon: 1, due_today: 1)
  end
end
