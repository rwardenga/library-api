class AddOrderingIndexToBorrowings < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  # Serves GET /borrowings (newest first) without sorting the whole, ever-growing
  # table on every page. A book's history has its own index (book_id first).
  def change
    add_index :borrowings, %i[borrowed_at id], order: { borrowed_at: :desc, id: :desc }, algorithm: :concurrently
  end
end
