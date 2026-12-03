class ApiError::BadRequest < ApiError
  problem type: "bad-request", status: :bad_request
end
