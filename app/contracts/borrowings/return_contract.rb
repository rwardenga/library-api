# The :id path segment of PATCH /api/v1/borrowings/:id/return. Params schema:
# path segments are strings, so "7" is coerced and "7abc" is rejected.
Borrowings::ReturnContract = Dry::Schema.Params do
  required(:id).filled(:integer)
end
