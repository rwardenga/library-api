module ProblemDetails
  # The problem details object sent to the client.
  #
  # Standard members: type, title, status, detail, instance. `type` is a short,
  # stable identifier (a relative URI reference, e.g. "book-already-borrowed").
  # Extension members: request_id (always, to correlate with logs) and
  # whatever the error carries (e.g. `errors` for validation failures).
  Document = Data.define(:type, :title, :status, :detail, :instance, :request_id, :extensions) do
    def self.from_error(error, request:)
      new(
        type: error.type,
        title: error.title,
        status: error.status,
        detail: error.detail,
        instance: request.original_fullpath.split("?").first,
        request_id: request.request_id,
        extensions: error.extensions
      )
    end

    def as_json(*)
      { type:, title:, status:, detail:, instance:, request_id: }.compact.merge(extensions).as_json
    end
  end
end
