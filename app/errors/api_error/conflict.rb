# Base for business rule conflicts. Subclass it with a specific type
# (e.g. "book-already-borrowed") so clients can tell conflicts apart.
class ApiError::Conflict < ApiError
  problem type: "conflict", status: :conflict
end
