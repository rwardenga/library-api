# Preview at http://localhost:3000/rails/mailers/borrowing_mailer
class BorrowingMailerPreview < ActionMailer::Preview
  def due_soon
    BorrowingMailer.with(borrowing: sample_borrowing(due_in: 3)).due_soon
  end

  def due_today
    BorrowingMailer.with(borrowing: sample_borrowing(due_in: 0)).due_today
  end

  private

  # Unsaved records: previews work on an empty database and change nothing.
  def sample_borrowing(due_in:)
    borrowed_at = (Borrowing::PERIOD - due_in.days).ago
    Borrowing.new(
      book: Book.new(serial_number: "000001", title: "Solaris", author: "Stanisław Lem"),
      reader: Reader.new(card_number: "100001", name: "Anna Nowak", email: "anna.nowak@example.com"),
      borrowed_at:,
      due_on: Borrowing.due_on_for(borrowed_at)
    )
  end
end
