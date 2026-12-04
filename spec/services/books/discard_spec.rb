RSpec.describe Books::Discard do
  it "soft deletes an available book" do
    book = create(:book)

    freeze_time do
      described_class.call(book:)
      expect(book.reload.discarded_at).to eq(Time.current)
    end
  end

  it "keeps the borrowing history" do
    book = create(:book)
    create(:borrowing, :returned, book:)

    expect { described_class.call(book:) }.not_to change(Borrowing, :count)
  end

  it "refuses to delete a borrowed book" do
    book = create(:book, :borrowed)

    expect { described_class.call(book:) }
      .to raise_error(Books::CurrentlyBorrowedError, "Book #{book.serial_number} is currently borrowed and cannot be deleted.")
    expect(book.reload).not_to be_discarded
  end

  it "refuses a book deleted by a concurrent request, keeping the original deletion time" do
    book = create(:book)
    Book.find(book.id).update!(discarded_at: 1.hour.ago)

    expect { described_class.call(book:) }.to raise_error(ApiError::NotFound, "Book not found.")
    expect(book.reload.discarded_at).to be_within(1.second).of(1.hour.ago)
  end

  it "sees a borrowing created after the book was loaded" do
    book = create(:book)
    book.borrowed? # caches active_borrowing as nil
    create(:borrowing, book:)

    expect { described_class.call(book:) }.to raise_error(Books::CurrentlyBorrowedError)
  end
end
