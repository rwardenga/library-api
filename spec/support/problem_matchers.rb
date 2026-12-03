# Asserts that the response is an RFC 9457 problem of the given type.
#
#   expect(response).to be_problem("book-already-borrowed", status: 409)
RSpec::Matchers.define :be_problem do |type, status:|
  match do |response|
    @body = response.parsed_body
    response.media_type == ProblemDetails::MEDIA_TYPE &&
      response.status == status &&
      @body["status"] == status &&
      @body["type"] == type
  end

  failure_message do |response|
    "expected #{status} problem of type #{type.inspect}, got #{response.status} " \
      "#{response.media_type}: #{response.body}"
  end
end
