# Adds a book to the catalog.
class Books::Create
  def self.call(serial_number:, title:, author:)
    book = Book.new(serial_number:, title:, author:)
    book.save!
    book
  rescue ActiveRecord::RecordNotUnique
    # A concurrent request took the serial number after the uniqueness
    # validation passed: report it exactly as the validation would.
    book.errors.add(:serial_number, :taken)
    raise ActiveRecord::RecordInvalid, book
  end
end
