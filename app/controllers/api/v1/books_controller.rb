class Api::V1::BooksController < ApplicationController
  def index
    pagy, books = pagy(:offset, Book.kept.includes(active_borrowing: :reader).order(:serial_number))

    render json: BookResource.new(books).serialize(meta: pagination_meta(pagy))
  end

  def show
    book = Book.kept.includes(borrowings: :reader).find_by!(serial_number: params[:serial_number])

    render json: BookDetailsResource.new(book)
  end

  def create
    book = Book.create!(validate!(Books::CreateContract))

    render json: BookResource.new(book), status: :created, location: api_v1_book_url(book)
  end

  def destroy
    Books::Discard.call(book: Book.kept.find_by!(serial_number: params[:serial_number]))

    head :no_content
  end
end
