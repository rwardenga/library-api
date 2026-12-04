class BorrowingResource
  include Alba::Resource

  root_key :borrowing, :borrowings

  attributes :id, :borrowed_at, :due_on, :returned_at

  one :book, resource: BookSummaryResource
  one :reader, resource: ReaderResource
end
