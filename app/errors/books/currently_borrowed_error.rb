class Books::CurrentlyBorrowedError < ApiError::Conflict
  problem type: "book-currently-borrowed"
end
