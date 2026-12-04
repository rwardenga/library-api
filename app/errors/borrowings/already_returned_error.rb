class Borrowings::AlreadyReturnedError < ApiError::Conflict
  problem type: "borrowing-already-returned"
end
