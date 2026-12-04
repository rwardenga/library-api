# A borrowing nested in a book: the book itself is the parent, so it is omitted.
class BookBorrowingResource
  include Alba::Resource

  attributes :id, :borrowed_at, :due_on, :returned_at

  one :reader, resource: ReaderResource
end
