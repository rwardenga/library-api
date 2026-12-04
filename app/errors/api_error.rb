# Base class for every error the API reports as an RFC 9457 problem.
#
# Subclasses declare their problem type once, next to the code that raises them,
# and inherit the HTTP status unless they set one. The type is a stable
# identifier clients can dispatch on; titles live in config/locales
# (problems.title.<type>).
#
#   class Borrowings::BookAlreadyBorrowedError < ApiError::Conflict # 409
#     problem type: "book-already-borrowed"
#   end
#
#   raise Borrowings::BookAlreadyBorrowedError, "Book 123456 is already borrowed"
#
# The base class itself stands for "about:blank": a problem with no semantics
# beyond its HTTP status. Used for statuses we have no dedicated type for.
class ApiError < StandardError
  BLANK_TYPE = "about:blank".freeze

  class_attribute :problem_type, instance_writer: false, default: BLANK_TYPE
  class_attribute :problem_status, instance_writer: false, default: 500

  # Framework exceptions .from_exception maps to a specific problem. Controllers
  # rescue exactly these (ProblemRendering); anything else goes to the exceptions app.
  MAPPED_EXCEPTIONS = [
    ActiveRecord::RecordNotFound,
    ActiveRecord::RecordInvalid,
    ActiveRecord::RecordNotUnique,
    ActionDispatch::Http::Parameters::ParseError,
    ActionController::ParameterMissing
  ].freeze

  class << self
    # status defaults to the parent's, so e.g. ApiError::Conflict subclasses only declare a type.
    def problem(type:, status: problem_status)
      self.problem_type = type
      self.problem_status = Rack::Utils.status_code(status)
    end

    # Converts any exception into the ApiError to report. The single place that
    # maps framework exceptions, used by controllers and the exceptions app alike.
    def from_exception(exception)
      case exception
      when ApiError
        exception
      when ActiveRecord::RecordNotFound
        ApiError::NotFound.new("#{exception.model&.underscore&.humanize || "Resource"} not found.")
      when ActiveRecord::RecordInvalid
        ApiError::ValidationFailed.from_active_model(exception.record.errors)
      when ActiveRecord::RecordNotUnique
        ApiError::Conflict.new("The request conflicts with the current state of the resource.")
      when ActionDispatch::Http::Parameters::ParseError
        ApiError::BadRequest.new("The request body is not valid JSON.")
      when ActionController::ParameterMissing
        ApiError::BadRequest.new("Required parameter is missing: #{exception.param}.")
      else
        for_status(ActionDispatch::ExceptionWrapper.status_code_for_exception(exception.class.name))
      end
    end

    def for_status(status)
      generic = generic_types.find { |error_class| error_class.problem_status == status }
      generic ? generic.new : ApiError.new(status:)
    end

    def generic_types
      [ ApiError::BadRequest, ApiError::NotFound, ApiError::Conflict, ApiError::ValidationFailed, ApiError::InternalServerError ]
    end

    def problem_title
      I18n.t(problem_type.tr("-", "_"), scope: %i[problems title],
                                        default: Rack::Utils::HTTP_STATUS_CODES.fetch(problem_status))
    end
  end

  attr_reader :detail, :extensions

  # detail     - human-readable explanation specific to this occurrence.
  # status     - only for the base (about:blank) class, to report any HTTP status.
  # extensions - extra members serialized at the top level of the problem.
  def initialize(detail = nil, status: nil, **extensions)
    @detail = detail
    @status = status && Rack::Utils.status_code(status)
    @extensions = extensions
    super(detail || title)
  end

  def type = problem_type

  def status = @status || problem_status

  def blank_type? = type == BLANK_TYPE

  def title
    blank_type? ? Rack::Utils::HTTP_STATUS_CODES.fetch(status) : self.class.problem_title
  end
end
