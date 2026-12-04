# Marks a borrowed book as returned.
class Borrowings::Return
  def self.call(borrowing:)
    # Lock the book row, like every service that changes a book's state, so a
    # return serializes with borrows and deletes of the same book. Reload the
    # borrowing under the lock: of two concurrent returns, the second sees returned_at.
    borrowing.book.with_lock do
      borrowing.reload

      unless borrowing.active?
        raise Borrowings::AlreadyReturnedError,
              "Borrowing #{borrowing.id} was already returned on #{borrowing.returned_at.to_date}."
      end

      borrowing.update!(returned_at: Time.current)
    end

    borrowing
  end
end
