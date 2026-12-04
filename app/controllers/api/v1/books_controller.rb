class Api::V1::BooksController < ApplicationController
  def index
    validate!(PaginationContract)
    pagy, books = pagy(:offset, Book.kept.includes(active_borrowing: :reader).order(:serial_number))

    render json: BookResource.new(books).serialize(meta: pagination_meta(pagy))
  end

  def show
    serial_number = validate!(Books::FindContract)[:serial_number]
    book = Book.includes(borrowings: :reader, active_borrowing: :reader).find_kept!(serial_number)

    render json: BookDetailsResource.new(book)
  end

  def create
    book = Book.new(validate!(Books::CreateContract))
    save_book!(book)

    render json: BookResource.new(book), status: :created, location: api_v1_book_url(book)
  end

  def destroy
    serial_number = validate!(Books::FindContract)[:serial_number]
    Books::Discard.call(book: Book.find_kept!(serial_number))

    head :no_content
  end

  private

  # A concurrent request may take the serial number after the uniqueness
  # validation passed: report it exactly as the validation would.
  def save_book!(book)
    book.save!
  rescue ActiveRecord::RecordNotUnique
    book.errors.add(:serial_number, :taken)
    raise ActiveRecord::RecordInvalid, book
  end
end
