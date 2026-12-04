class Borrowings::BookAlreadyBorrowedError < ApiError::Conflict
  problem type: "book-already-borrowed", status: :conflict
end
