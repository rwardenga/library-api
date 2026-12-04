# The :serial_number path segment of GET and DELETE /api/v1/books/:serial_number.
Books::FindContract = Dry::Schema.JSON do
  required(:serial_number).filled(:string, format?: LibraryNumber::FORMAT)
end
