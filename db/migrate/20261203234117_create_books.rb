class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.string :serial_number, null: false
      t.string :title, null: false
      t.string :author, null: false
      t.datetime :discarded_at
      t.timestamps

      # Unique across discarded books too: serial numbers identify a physical
      # copy and are never reused.
      t.index :serial_number, unique: true
      t.check_constraint "serial_number ~ '^[0-9]{6}$'", name: "books_serial_number_format"
      t.check_constraint "char_length(title) BETWEEN 1 AND 255", name: "books_title_length"
      t.check_constraint "char_length(author) BETWEEN 1 AND 255", name: "books_author_length"
    end
  end
end
