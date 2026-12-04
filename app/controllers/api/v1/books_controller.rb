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
    book = Books::Create.call(**validate!(Books::CreateContract))

    render json: BookResource.new(book), status: :created, location: api_v1_book_url(book)
  end

  def destroy
    serial_number = validate!(Books::FindContract)[:serial_number]
    Books::Discard.call(book: Book.find_kept!(serial_number))

    head :no_content
  end
end
