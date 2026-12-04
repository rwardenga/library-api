class Api::V1::BooksController < ApplicationController
  def index
    pagy, books = pagy(:offset, Book.kept.includes(active_borrowing: :reader).order(:serial_number))

    render json: BookResource.new(books).serialize(meta: pagination_meta(pagy))
  end

  def show
    book = Book.kept.includes(borrowings: :reader, active_borrowing: :reader).find_by!(serial_number: params[:serial_number])

    render json: BookDetailsResource.new(book)
  end

  def create
    book = Book.create!(validate!(Books::CreateContract))

    render json: BookResource.new(book), status: :created, location: api_v1_book_url(book)
  rescue ActiveRecord::RecordNotUnique
    # A concurrent request took the serial number after the uniqueness validation
    # passed: report it the same way as the validation would.
    raise ApiError::ValidationFailed.new(errors: [ { pointer: "/serial_number", code: "taken", detail: "has already been taken" } ])
  end

  def destroy
    Books::Discard.call(book: Book.kept.find_by!(serial_number: params[:serial_number]))

    head :no_content
  end
end
