RSpec.describe Book do
  subject(:book) { build(:book) }

  describe "validations" do
    it { is_expected.to validate_presence_of(:serial_number) }
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_presence_of(:author) }
    it { is_expected.to validate_length_of(:title).is_at_most(255) }
    it { is_expected.to validate_length_of(:author).is_at_most(255) }
    it { is_expected.to validate_uniqueness_of(:serial_number).ignoring_case_sensitivity }
    it { is_expected.to allow_values("000001", "123456").for(:serial_number) }
    it { is_expected.not_to allow_values("12345", "1234567", "12a456", " 123456").for(:serial_number) }
  end

  describe "associations" do
    it { is_expected.to have_many(:borrowings).dependent(:restrict_with_exception) }
    it { is_expected.to have_one(:active_borrowing).class_name("Borrowing") }
  end

  it "squishes title and author" do
    expect(build(:book, title: "  The   Hobbit ", author: " J.R.R.  Tolkien ")).to have_attributes(
      title: "The Hobbit", author: "J.R.R. Tolkien"
    )
  end

  describe ".kept" do
    it "excludes discarded books" do
      kept = create(:book)
      create(:book, :discarded)

      expect(described_class.kept).to contain_exactly(kept)
    end
  end

  describe "#borrowed?" do
    it "is true with an active borrowing" do
      expect(create(:book, :borrowed)).to be_borrowed
    end

    it "is false when every borrowing was returned" do
      book = create(:book)
      create(:borrowing, :returned, book:)

      expect(book).not_to be_borrowed
    end
  end

  describe "#discard!" do
    it "marks the book as discarded and keeps its history" do
      book = create(:book)
      create(:borrowing, :returned, book:)

      freeze_time do
        book.discard!
        expect(book.reload).to have_attributes(discarded_at: Time.current, borrowings: be_one)
      end
    end
  end

  describe "database constraints" do
    let(:book) { create(:book) }

    it "rejects a malformed serial number" do
      expect { book.update_column(:serial_number, "12a456") }.to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a duplicate serial number, also of a discarded book" do
      create(:book, :discarded, serial_number: "123456")

      expect { build(:book, serial_number: "123456").save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects an empty title" do
      expect { book.update_column(:title, "") }.to raise_error(ActiveRecord::CheckViolation)
    end
  end
end
