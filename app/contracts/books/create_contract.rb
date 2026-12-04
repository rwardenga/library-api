# Shape and types of the POST /api/v1/books body. Unknown keys are dropped.
Books::CreateContract = Dry::Schema.JSON do
  required(:serial_number).filled(:string, format?: LibraryNumber::FORMAT)
  required(:title).filled(:string, max_size?: 255)
  required(:author).filled(:string, max_size?: 255)
end
