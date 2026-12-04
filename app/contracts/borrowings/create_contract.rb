# Body of POST /api/v1/borrowings.
Borrowings::CreateContract = Dry::Schema.JSON do
  required(:serial_number).filled(:string, format?: LibraryNumber::FORMAT)
  required(:card_number).filled(:string, format?: LibraryNumber::FORMAT)
end
