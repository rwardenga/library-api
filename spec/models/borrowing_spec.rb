RSpec.describe Borrowing do
  subject(:borrowing) { build(:borrowing) }

  it { is_expected.to belong_to(:book) }
  it { is_expected.to belong_to(:reader) }
  it { is_expected.to validate_presence_of(:borrowed_at) }
  it { is_expected.to validate_presence_of(:due_on) }

  it "rejects a return before the borrow date" do
    borrowing.returned_at = borrowing.borrowed_at - 1.minute

    expect(borrowing).not_to be_valid
    expect(borrowing.errors.details[:returned_at]).to include(error: :before_borrowed_at)
  end

  describe ".due_on_for" do
    it "is 30 days later, as a date in the library time zone" do
      borrowed_at = Time.zone.parse("2026-12-03 23:30")

      expect(described_class.due_on_for(borrowed_at)).to eq(Date.new(2027, 1, 2))
    end
  end

  describe "scopes" do
    it "splits active and returned borrowings" do
      active = create(:borrowing)
      returned = create(:borrowing, :returned)

      expect(described_class.active).to contain_exactly(active)
      expect(described_class.returned).to contain_exactly(returned)
    end
  end

  describe "database constraints" do
    let(:book) { create(:book) }

    it "allows only one active borrowing per book" do
      create(:borrowing, book:)

      expect { build(:borrowing, book:).save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new borrowing once the previous one was returned" do
      create(:borrowing, :returned, book:)

      expect(create(:borrowing, book:)).to be_persisted
    end

    it "rejects a return before the borrow date" do
      borrowing = create(:borrowing)

      expect { borrowing.update_column(:returned_at, borrowing.borrowed_at - 1.minute) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "prevents deleting a book that has borrowings" do
      create(:borrowing, book:)

      expect { book.delete }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
