# rswag: an error response, documented as application/problem+json with the
# shared Problem schema narrowed to one `type`. run_test! checks the status and
# validates the body against that schema, so a different type fails the spec.
#
#   problem_response "409", "book-already-borrowed", "the book is already borrowed" do
#     before { create(:borrowing, book:) }
#     run_test!
#   end
module ProblemResponse
  def problem_response(code, type, description, &)
    response(code, "`#{type}`: #{description}") do
      # rswag takes content types from the operation's `produces`: override it for this response only.
      metadata[:operation] = metadata[:operation].merge(produces: [ ProblemDetails::MEDIA_TYPE ])
      schema allOf: [
        { "$ref" => "#/components/schemas/Problem" },
        { type: :object, properties: { type: { type: :string, enum: [ type ] } } }
      ]

      instance_exec(&)
    end
  end
end

# A request body sent as is: rswag serializes body parameters with #to_json,
# so this is how a spec sends malformed JSON.
RawJson = Data.define(:json) do
  def to_json(*) = json
end

RSpec.configure { |config| config.extend ProblemResponse, type: :request }
