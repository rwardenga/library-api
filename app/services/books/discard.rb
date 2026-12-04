# Soft deletes a book. A borrowed book cannot be deleted: it has to be returned first.
class Books::Discard
  def self.call(book:)
    # Row lock serializes this with a concurrent borrow of the same book
    # (Borrowings::Create locks the book too). lock! reloads, so borrowed? is fresh.
    book.with_lock do
      raise ApiError::NotFound, "Book not found." if book.discarded? # deleted by a concurrent request

      if book.borrowed?
        raise Books::CurrentlyBorrowedError, "Book #{book.serial_number} is currently borrowed and cannot be deleted."
      end

      book.discard!
    end
  end
end
