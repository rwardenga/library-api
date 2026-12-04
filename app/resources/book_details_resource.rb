# A book together with its full borrowing history, newest first.
class BookDetailsResource < BookResource
  many :borrowings, proc { |borrowings| borrowings.sort_by(&:borrowed_at).reverse }, resource: BookBorrowingResource
end
