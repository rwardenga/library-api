class ReplaceBookIdIndexOnBorrowings < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  # A book's history (book.borrowings, newest first) is read straight from this
  # index, without a sort. It also covers every lookup by book_id alone (the
  # foreign key included), so the plain book_id index is redundant.
  def change
    add_index :borrowings, %i[book_id borrowed_at id], order: { borrowed_at: :desc, id: :desc },
                                                       name: "index_borrowings_on_book_id_and_borrowed_at_and_id",
                                                       algorithm: :concurrently
    remove_index :borrowings, :book_id, name: "index_borrowings_on_book_id", algorithm: :concurrently
  end
end
