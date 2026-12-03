require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_format = :yaml
  config.openapi_specs = {
    "v1/openapi.yaml" => {
      openapi: "3.0.3",
      info: {
        title: "Library API",
        version: "v1",
        description: <<~MD
          API for library staff to manage books and their borrowings.

          Errors follow [RFC 9457 Problem Details](https://www.rfc-editor.org/rfc/rfc9457)
          (`application/problem+json`). `type` is a stable identifier to dispatch on
          (e.g. `book-already-borrowed`), `title` and `detail` are human-readable.
        MD
      },
      servers: [ { url: "http://localhost:3000" } ],
      paths: {},
      components: {
        schemas: {
          Problem: {
            type: :object,
            description: "RFC 9457 problem details.",
            properties: {
              type: { type: :string, description: "Stable identifier of the problem type.", example: "not-found" },
              title: { type: :string, example: "Resource not found" },
              status: { type: :integer, example: 404 },
              detail: { type: :string, example: "Book not found." },
              instance: { type: :string, description: "Path of the request that caused the problem.", example: "/api/v1/books/123456" },
              request_id: { type: :string, description: "Correlates the problem with server logs (X-Request-Id).", example: "2f1b0c4e-9d7a-4f63-8a51-1c2d3e4f5a6b" },
              errors: {
                type: :array,
                description: "Field-level errors (validation-error only).",
                items: { "$ref" => "#/components/schemas/FieldError" }
              }
            },
            required: %w[type title status request_id],
            additionalProperties: false
          },
          FieldError: {
            type: :object,
            properties: {
              pointer: { type: :string, description: "JSON Pointer (RFC 6901) to the invalid member of the request body.", example: "/serial_number" },
              code: { type: :string, description: "Stable machine-readable error code.", example: "format" },
              detail: { type: :string, example: "is in invalid format" }
            },
            required: %w[pointer code detail],
            additionalProperties: false
          }
        }
      }
    }
  }
end
