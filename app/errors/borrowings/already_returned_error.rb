class Borrowings::AlreadyReturnedError < ApiError::Conflict
  problem type: "borrowing-already-returned", status: :conflict
end
