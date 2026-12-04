# A book together with its full borrowing history, newest first.
class BookDetailsResource < BookResource
  many :borrowings, resource: BookBorrowingResource
end
