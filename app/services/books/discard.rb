# Soft deletes a book. A borrowed book cannot be deleted: it has to be returned first.
class Books::Discard
  def self.call(book:)
    book.with_kept_lock do
      if book.borrowed?
        raise Books::CurrentlyBorrowedError, "Book #{book.serial_number} is currently borrowed and cannot be deleted."
      end

      book.discard!
    end
  end
end
