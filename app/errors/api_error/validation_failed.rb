# 422 with field-level errors as an `errors` extension member, following the
# example in RFC 9457 section 3: [{ pointer:, code:, detail: }].
class ApiError::ValidationFailed < ApiError
  problem type: "validation-error", status: :unprocessable_content

  DEFAULT_DETAIL = "The request contains invalid data.".freeze

  class << self
    def from_active_model(errors)
      new(errors: errors.map { |error| entry([ error.attribute ], error.type, error.message) })
    end

    def from_dry_schema(result)
      new(errors: result.errors.map { |message| entry(message.path, message.predicate, message.text) })
    end

    private

    def entry(path, code, detail)
      { pointer: JsonPointer.build(path), code: code.to_s.delete_suffix("?"), detail: }
    end
  end

  def initialize(detail = DEFAULT_DETAIL, errors: [])
    super(detail, errors:)
  end

  def errors = extensions.fetch(:errors)
end
