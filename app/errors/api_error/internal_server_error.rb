class ApiError::InternalServerError < ApiError
  problem type: "internal-server-error", status: :internal_server_error
end
