module Pagination
  extend ActiveSupport::Concern

  included do
    include Pagy::Method
  end

  private

  def pagination_meta(pagy)
    { page: pagy.page, limit: pagy.limit, count: pagy.count, pages: pagy.pages }
  end
end
