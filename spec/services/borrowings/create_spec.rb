RSpec.describe Borrowings::Create do
  let(:book) { create(:book) }
  let(:reader) { create(:reader) }

  it "lends the book for 30 days from now" do
    travel_to Time.zone.parse("2026-12-04 10:00") do
      borrowing = described_class.call(book:, reader:)

      expect(borrowing).to be_persisted.and have_attributes(
        book:, reader:, borrowed_at: Time.current, due_on: Date.new(2027, 1, 3), returned_at: nil
      )
    end
  end

  it "refuses a book that is already borrowed, naming the due date" do
    active = create(:borrowing, book:)

    expect { described_class.call(book:, reader:) }.to raise_error(
      Borrowings::BookAlreadyBorrowedError, "Book #{book.serial_number} is already borrowed (due on #{active.due_on})."
    )
  end

  it "sees a borrowing created after the book was loaded" do
    book.borrowed? # caches active_borrowing as nil
    create(:borrowing, book:)

    expect { described_class.call(book:, reader:) }.to raise_error(Borrowings::BookAlreadyBorrowedError)
  end

  it "refuses a book deleted after it was loaded" do
    Book.find(book.id).discard!

    expect { described_class.call(book:, reader:) }.to raise_error(ApiError::NotFound, "Book not found.")
  end

  it "turns a unique index violation into book-already-borrowed" do
    create(:borrowing, book:)
    allow(book).to receive(:borrowed?).and_return(false) # simulates a race past the app-level check

    expect { described_class.call(book:, reader:) }.to raise_error(Borrowings::BookAlreadyBorrowedError)
    expect(book.borrowings.count).to eq(1)
  end
end
