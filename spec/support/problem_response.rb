# rswag: an error response documented as application/problem+json with the
# shared Problem schema. rswag takes content types from the operation's
# `produces`, so the override is scoped to this response's example group.
module ProblemResponse
  def problem_response(code, description, &)
    response(code, description) do
      metadata[:operation] = metadata[:operation].merge(produces: [ ProblemDetails::MEDIA_TYPE ])
      schema "$ref" => "#/components/schemas/Problem"

      instance_exec(&)
    end
  end
end

RSpec.configure { |config| config.extend ProblemResponse, type: :request }
