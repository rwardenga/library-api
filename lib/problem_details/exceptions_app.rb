module ProblemDetails
  # Renders exceptions that escape controllers (routing errors, middleware
  # failures, unhandled 500s) in the same format as the rest of the API.
  # Configured as config.exceptions_app. Unhandled errors never expose their
  # message: the response carries only the status and the request_id.
  module ExceptionsApp
    def self.call(env)
      request = ActionDispatch::Request.new(env)
      error = ApiError.from_exception(request.get_header("action_dispatch.exception"))
      document = Document.from_error(error, request:)
      body = request.head? ? [] : [ document.to_json ]

      [ document.status, { "content-type" => "#{MEDIA_TYPE}; charset=utf-8" }, body ]
    end
  end
end
