class ApiError::NotFound < ApiError
  problem type: "not-found", status: :not_found
end
