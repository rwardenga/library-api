# Lends a book to a reader for Borrowing::PERIOD.
class Borrowings::Create
  def self.call(book:, reader:)
    book.with_kept_lock do
      raise already_borrowed(book) if book.borrowed?

      borrowed_at = Time.current
      book.borrowings.create!(reader:, borrowed_at:, due_on: Borrowing.due_on_for(borrowed_at))
    end
  rescue ActiveRecord::RecordNotUnique
    # Last line of defense: the partial unique index on active borrowings.
    raise already_borrowed(book.reload)
  end

  def self.already_borrowed(book)
    # active_borrowing can be nil on the RecordNotUnique path: the conflicting
    # borrowing may be returned before we reload.
    due = " (due on #{book.active_borrowing.due_on})" if book.active_borrowing
    Borrowings::BookAlreadyBorrowedError.new("Book #{book.serial_number} is already borrowed#{due}.")
  end
  private_class_method :already_borrowed
end
