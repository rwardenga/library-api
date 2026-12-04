# A borrowing on its own: the nested shape plus the book it belongs to.
class BorrowingResource < BookBorrowingResource
  root_key :borrowing, :borrowings

  one :book, resource: BookSummaryResource
end
