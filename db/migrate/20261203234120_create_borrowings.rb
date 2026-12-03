class CreateBorrowings < ActiveRecord::Migration[8.1]
  def change
    create_table :borrowings do |t|
      t.references :book, null: false, foreign_key: true
      t.references :reader, null: false, foreign_key: true
      t.datetime :borrowed_at, null: false
      t.date :due_on, null: false
      t.datetime :returned_at
      t.datetime :due_soon_reminder_sent_at
      t.datetime :due_today_reminder_sent_at
      t.timestamps

      # A book can have at most one active (not returned) borrowing. Guards
      # against concurrent borrow requests that both pass the app-level check.
      t.index :book_id, unique: true, where: "returned_at IS NULL", name: "index_borrowings_on_book_id_active"
      # Daily reminder lookups scan only active borrowings by due date.
      t.index :due_on, where: "returned_at IS NULL", name: "index_borrowings_on_due_on_active"
      t.check_constraint "returned_at IS NULL OR returned_at >= borrowed_at", name: "borrowings_returned_after_borrowed"
    end
  end
end
