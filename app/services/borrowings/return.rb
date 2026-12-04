# Marks a borrowed book as returned.
class Borrowings::Return
  def self.call(borrowing:)
    # Row lock: of two concurrent returns, the second one sees returned_at set.
    borrowing.with_lock do
      unless borrowing.active?
        raise Borrowings::AlreadyReturnedError,
              "Borrowing #{borrowing.id} was already returned on #{borrowing.returned_at.to_date}."
      end

      borrowing.update!(returned_at: Time.current)
    end

    borrowing
  end
end
