# Shape and types of the POST /api/v1/books body. Unknown keys are dropped.
# Lengths are left to the model, which checks them after normalizing whitespace.
Books::CreateContract = Dry::Schema.JSON do
  required(:serial_number).filled(:string, format?: LibraryNumber::FORMAT)
  required(:title).filled(:string)
  required(:author).filled(:string)
end
