# Query of GET /api/v1/borrowings. Params schema: coerces "true"/"false".
# Pagination params (page, limit) are handled by pagy.
Borrowings::IndexContract = Dry::Schema.Params do
  optional(:active).filled(:bool)
end
