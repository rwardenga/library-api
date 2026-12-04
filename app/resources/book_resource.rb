class BookResource
  include Alba::Resource

  root_key :book, :books

  attributes :serial_number, :title, :author, :status

  one :current_borrowing, source: proc { active_borrowing }, resource: BookBorrowingResource
end
