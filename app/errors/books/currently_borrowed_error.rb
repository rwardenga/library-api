class Books::CurrentlyBorrowedError < ApiError::Conflict
  problem type: "book-currently-borrowed", status: :conflict
end
