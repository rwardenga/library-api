RSpec.describe Borrowings::Return do
  it "marks the borrowing as returned now" do
    borrowing = create(:borrowing, borrowed_at: 1.day.ago)

    freeze_time do
      described_class.call(borrowing:)
      expect(borrowing.reload.returned_at).to eq(Time.current)
    end
  end

  it "refuses a borrowing that was already returned" do
    borrowing = create(:borrowing, :returned)

    expect { described_class.call(borrowing:) }.to raise_error(
      Borrowings::AlreadyReturnedError, "Borrowing #{borrowing.id} was already returned on #{borrowing.returned_at.to_date}."
    )
  end

  it "locks the book, like the other services that change its state" do
    borrowing = create(:borrowing)
    book = borrowing.book
    allow(book).to receive(:with_lock).and_call_original

    described_class.call(borrowing:)

    expect(book).to have_received(:with_lock)
  end

  it "sees a return made after the borrowing was loaded" do
    borrowing = create(:borrowing)
    Borrowing.find(borrowing.id).update!(returned_at: Time.current)

    expect { described_class.call(borrowing:) }.to raise_error(Borrowings::AlreadyReturnedError)
  end
end
