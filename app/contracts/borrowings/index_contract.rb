# Query of GET /api/v1/borrowings. Params schema: coerces "true"/"false".
Borrowings::IndexContract = Dry::Schema.Params(parent: PaginationContract) do
  optional(:active).filled(:bool)
end
