# 422 with field-level errors as an `errors` extension member, following the
# example in RFC 9457 section 3: [{ pointer:, code:, detail: }].
#
# Codes form one vocabulary, whichever layer found the error: Rails validation
# error types (blank, taken, too_long, invalid...), plus `missing` and
# `invalid_type` for what only the contract can detect. dry-schema predicates
# are translated to it; unknown predicates pass through without the "?".
class ApiError::ValidationFailed < ApiError
  problem type: "validation-error", status: :unprocessable_content

  DEFAULT_DETAIL = "The request contains invalid data.".freeze

  TYPE_PREDICATES = %i[
    str? int? float? decimal? bool? true? false? array? hash? date? time? date_time? nil? type?
  ].freeze

  DRY_SCHEMA_CODES = {
    key?: :missing,
    filled?: :blank,
    format?: :invalid,
    max_size?: :too_long,
    min_size?: :too_short,
    size?: :wrong_length,
    included_in?: :inclusion,
    excluded_from?: :exclusion,
    gt?: :greater_than,
    gteq?: :greater_than_or_equal_to,
    lt?: :less_than,
    lteq?: :less_than_or_equal_to
  }.merge(TYPE_PREDICATES.index_with(:invalid_type)).freeze

  class << self
    def from_active_model(errors)
      new(errors: errors.map { |error| entry([ error.attribute ], error.type, error.message) })
    end

    def from_dry_schema(result)
      new(errors: result.errors.map { |message| entry(message.path, dry_schema_code(message.predicate), message.text) })
    end

    private

    def dry_schema_code(predicate) = DRY_SCHEMA_CODES.fetch(predicate) { predicate.to_s.delete_suffix("?") }

    def entry(path, code, detail)
      { pointer: JsonPointer.build(path), code: code.to_s, detail: }
    end
  end

  def initialize(detail = DEFAULT_DETAIL, errors: [])
    super(detail, errors:)
  end

  def errors = extensions.fetch(:errors)
end
