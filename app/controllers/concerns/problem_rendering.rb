# Renders errors raised in controllers as RFC 9457 problem details.
module ProblemRendering
  extend ActiveSupport::Concern

  RESCUED_EXCEPTIONS = [
    ApiError,
    ActiveRecord::RecordNotFound,
    ActiveRecord::RecordInvalid,
    ActiveRecord::RecordNotUnique,
    ActionController::ParameterMissing,
    ActionDispatch::Http::Parameters::ParseError
  ].freeze

  included do
    rescue_from(*RESCUED_EXCEPTIONS) { |exception| render_problem(ApiError.from_exception(exception)) }
  end

  private

  def render_problem(error)
    document = ProblemDetails::Document.from_error(error, request:)
    render json: document, status: document.status, content_type: ProblemDetails::MEDIA_TYPE
  end
end
