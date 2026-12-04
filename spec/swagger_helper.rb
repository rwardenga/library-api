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
        parameters: {
          Page: {
            name: :page, in: :query, required: false,
            schema: { type: :integer, minimum: 1, default: 1 }
          },
          Limit: {
            name: :limit, in: :query, required: false,
            schema: { type: :integer, minimum: 1, maximum: Pagy::OPTIONS[:client_limit], default: Pagy::OPTIONS[:limit] }
          }
        },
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
          Reader: {
            type: :object,
            properties: {
              card_number: { type: :string, pattern: "^[0-9]{6}$", example: "100001" },
              name: { type: :string, example: "Anna Nowak" },
              email: { type: :string, format: :email, example: "anna.nowak@example.com" }
            },
            required: %w[card_number name email],
            additionalProperties: false
          },
          BookBorrowing: {
            type: :object,
            description: "A borrowing nested in its book.",
            properties: {
              id: { type: :integer, example: 17 },
              borrowed_at: { type: :string, format: "date-time", example: "2026-12-04T10:00:00.000+01:00" },
              due_on: { type: :string, format: :date, description: "30 days after borrowed_at.", example: "2027-01-03" },
              returned_at: { type: :string, format: "date-time", nullable: true, example: nil },
              reader: { "$ref" => "#/components/schemas/Reader" }
            },
            required: %w[id borrowed_at due_on returned_at reader],
            additionalProperties: false
          },
          BookSummary: {
            type: :object,
            properties: {
              serial_number: { type: :string, pattern: "^[0-9]{6}$", example: "000001" },
              title: { type: :string, example: "Solaris" },
              author: { type: :string, example: "Stanisław Lem" }
            },
            required: %w[serial_number title author],
            additionalProperties: false
          },
          Borrowing: {
            type: :object,
            properties: {
              id: { type: :integer, example: 17 },
              borrowed_at: { type: :string, format: "date-time", example: "2026-12-04T10:00:00.000+01:00" },
              due_on: { type: :string, format: :date, description: "30 days after borrowed_at.", example: "2027-01-03" },
              returned_at: { type: :string, format: "date-time", nullable: true, example: nil },
              book: { "$ref" => "#/components/schemas/BookSummary" },
              reader: { "$ref" => "#/components/schemas/Reader" }
            },
            required: %w[id borrowed_at due_on returned_at book reader],
            additionalProperties: false
          },
          Book: {
            type: :object,
            properties: {
              serial_number: { type: :string, pattern: "^[0-9]{6}$", example: "000001" },
              title: { type: :string, example: "Solaris" },
              author: { type: :string, example: "Stanisław Lem" },
              status: { type: :string, enum: %w[available borrowed] },
              current_borrowing: {
                description: "The active borrowing, null when the book is available.",
                nullable: true,
                allOf: [ { "$ref" => "#/components/schemas/BookBorrowing" } ]
              }
            },
            # No additionalProperties: false, BookDetails extends it via allOf.
            required: %w[serial_number title author status current_borrowing]
          },
          BookDetails: {
            allOf: [
              { "$ref" => "#/components/schemas/Book" },
              {
                type: :object,
                properties: {
                  borrowings: {
                    type: :array,
                    description: "Full borrowing history, newest first.",
                    items: { "$ref" => "#/components/schemas/BookBorrowing" }
                  }
                },
                required: %w[borrowings]
              }
            ]
          },
          PaginationMeta: {
            type: :object,
            properties: {
              page: { type: :integer, example: 1 },
              limit: { type: :integer, example: 20 },
              count: { type: :integer, description: "Total number of records.", example: 42 },
              pages: { type: :integer, example: 3 }
            },
            required: %w[page limit count pages],
            additionalProperties: false
          },
          FieldError: {
            type: :object,
            properties: {
              pointer: { type: :string, description: "JSON Pointer (RFC 6901) to the invalid member of the request body.", example: "/serial_number" },
              code: {
                type: :string,
                description: "Stable machine-readable error code, the same whichever layer found the error: " \
                             "missing, invalid_type, blank, invalid, too_long, too_short, wrong_length, taken, inclusion, exclusion.",
                example: "invalid"
              },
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
