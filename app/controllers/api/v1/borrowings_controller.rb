class Api::V1::BorrowingsController < ApplicationController
  def index
    filter = validate!(Borrowings::IndexContract, request.query_parameters)
    scope = Borrowing.includes(:book, :reader).order(borrowed_at: :desc, id: :desc)
    scope = filter[:active] ? scope.active : scope.returned if filter.key?(:active)
    pagy, borrowings = pagy(:offset, scope)

    render json: BorrowingResource.new(borrowings).serialize(meta: pagination_meta(pagy))
  end

  def create
    input = validate!(Borrowings::CreateContract)
    borrowing = Borrowings::Create.call(
      book: Book.kept.find_by!(serial_number: input[:serial_number]),
      reader: Reader.find_by!(card_number: input[:card_number])
    )

    render json: BorrowingResource.new(borrowing), status: :created
  end

  def return_book
    borrowing = Borrowings::Return.call(borrowing: Borrowing.find(params[:id]))

    render json: BorrowingResource.new(borrowing)
  end
end
