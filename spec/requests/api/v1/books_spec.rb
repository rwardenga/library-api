require "swagger_helper"

RSpec.describe "Books" do
  path "/api/v1/books" do
    get "Lists books with their availability" do
      tags "Books"
      description "Books in the catalog (deleted books excluded), ordered by serial number, paginated."
      produces "application/json", "application/problem+json"
      parameter "$ref" => "#/components/parameters/Page"
      parameter "$ref" => "#/components/parameters/Limit"

      response "200", "books" do
        schema type: :object,
               properties: {
                 books: { type: :array, items: { "$ref" => "#/components/schemas/Book" } },
                 meta: { "$ref" => "#/components/schemas/PaginationMeta" }
               },
               required: %w[books meta]

        let!(:borrowed) { create(:book, :borrowed, serial_number: "000002") }

        before do
          create(:book, serial_number: "000001")
          create(:book, :discarded, serial_number: "000003")
        end

        run_test! do
          books = response.parsed_body["books"]
          expect(books.pluck("serial_number")).to eq(%w[000001 000002])
          expect(books.pluck("status")).to eq(%w[available borrowed])
          expect(books.last.dig("current_borrowing", "reader", "card_number")).to eq(borrowed.active_borrowing.reader.card_number)
          expect(response.parsed_body["meta"]).to eq("page" => 1, "limit" => 20, "count" => 2, "pages" => 1)
        end
      end

      response "200", "second page" do
        let(:page) { 2 }
        let(:limit) { 2 }

        before { create_list(:book, 3) }

        run_test! do
          expect(response.parsed_body["books"].size).to eq(1)
          expect(response.parsed_body["meta"]).to include("page" => 2, "pages" => 2, "count" => 3)
        end
      end

      response "422", "invalid pagination" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:page) { 0 }
        let(:limit) { 101 }

        run_test! do
          expect(response).to be_problem("validation-error", status: 422)
          expect(response.parsed_body["errors"].pluck("pointer", "code")).to contain_exactly(
            [ "/page", "greater_than_or_equal_to" ], [ "/limit", "less_than_or_equal_to" ]
          )
        end
      end
    end

    post "Adds a book" do
      tags "Books"
      consumes "application/json"
      produces "application/json", "application/problem+json"
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: {
          serial_number: { type: :string, pattern: "^[0-9]{6}$", example: "123456" },
          title: { type: :string, maxLength: 255, example: "Solaris" },
          author: { type: :string, maxLength: 255, example: "Stanisław Lem" }
        },
        required: %w[serial_number title author]
      }

      let(:body) { { serial_number: "123456", title: "Solaris", author: "Stanisław Lem" } }

      response "201", "book added" do
        schema type: :object, properties: { book: { "$ref" => "#/components/schemas/Book" } }, required: %w[book]
        header "Location", schema: { type: :string }, description: "URL of the new book"

        run_test! do
          expect(response.parsed_body["book"]).to include("serial_number" => "123456", "status" => "available")
          expect(response.location).to end_with("/api/v1/books/123456")
          expect(Book.find_by(serial_number: "123456")).to have_attributes(title: "Solaris", author: "Stanisław Lem")
        end
      end

      response "422", "invalid request body" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:body) { { serial_number: "12a", title: 123 } }

        run_test! do
          expect(response).to be_problem("validation-error", status: 422)
          expect(response.parsed_body["errors"]).to contain_exactly(
            { "pointer" => "/serial_number", "code" => "invalid", "detail" => "is in invalid format" },
            { "pointer" => "/title", "code" => "invalid_type", "detail" => "must be a string" },
            { "pointer" => "/author", "code" => "missing", "detail" => "is missing" }
          )
        end
      end

      response "422", "serial number already taken (also by a deleted book)" do
        schema "$ref" => "#/components/schemas/Problem"

        before { create(:book, :discarded, serial_number: "123456") }

        run_test! do
          expect(response).to be_problem("validation-error", status: 422)
          expect(response.parsed_body["errors"]).to eq(
            [ { "pointer" => "/serial_number", "code" => "taken", "detail" => "has already been taken" } ]
          )
        end
      end
    end
  end

  path "/api/v1/books/{serial_number}" do
    parameter name: :serial_number, in: :path, schema: { type: :string, pattern: "^[0-9]{6}$" }, example: "000001"

    get "Shows a book with its full borrowing history" do
      tags "Books"
      produces "application/json", "application/problem+json"

      response "200", "book with borrowing history" do
        schema type: :object, properties: { book: { "$ref" => "#/components/schemas/BookDetails" } }, required: %w[book]

        let(:book) { create(:book) }
        let(:serial_number) { book.serial_number }
        let!(:older) { create(:borrowing, :returned, book:, borrowed_at: 3.months.ago) }
        let!(:current) { create(:borrowing, book:, borrowed_at: 1.day.ago) }

        run_test! do
          body = response.parsed_body["book"]
          expect(body["status"]).to eq("borrowed")
          expect(body["borrowings"].pluck("id")).to eq([ current.id, older.id ])
          expect(body["borrowings"].last).to include("returned_at" => be_present, "reader" => include("email" => older.reader.email))
        end
      end

      response "404", "book not found or deleted" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:serial_number) { create(:book, :discarded).serial_number }

        run_test! do
          expect(response).to be_problem("not-found", status: 404)
          expect(response.parsed_body["detail"]).to eq("Book not found.")
        end
      end

      response "422", "serial number is not six digits" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:serial_number) { "12345a" }

        run_test! do
          expect(response).to be_problem("validation-error", status: 422)
          expect(response.parsed_body["errors"]).to eq(
            [ { "pointer" => "/serial_number", "code" => "invalid", "detail" => "is in invalid format" } ]
          )
        end
      end
    end

    delete "Deletes a book" do
      tags "Books"
      description "Soft delete: the book disappears from the catalog, its borrowing history is kept. " \
                  "Its serial number is never reused."
      produces "application/problem+json"

      response "204", "book deleted" do
        let(:book) { create(:book) }
        let(:serial_number) { book.serial_number }

        run_test! do
          expect(book.reload).to be_discarded
        end
      end

      response "404", "book not found or already deleted" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:serial_number) { create(:book, :discarded).serial_number }

        run_test! { expect(response).to be_problem("not-found", status: 404) }
      end

      response "409", "book is currently borrowed" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:book) { create(:book, :borrowed) }
        let(:serial_number) { book.serial_number }

        run_test! do
          expect(response).to be_problem("book-currently-borrowed", status: 409)
          expect(book.reload).not_to be_discarded
        end
      end

      response "422", "serial number is not six digits" do
        schema "$ref" => "#/components/schemas/Problem"
        let(:serial_number) { "1234567" }

        run_test! { expect(response).to be_problem("validation-error", status: 422) }
      end
    end
  end

  describe "POST /api/v1/books edge cases" do
    let(:headers) { { "CONTENT_TYPE" => "application/json" } }

    it "reports a serial number taken by a concurrent request as a validation error" do
      create(:book, serial_number: "123456")
      # Simulates the race: our uniqueness check ran before the other request's insert.
      uniqueness = Book.validators_on(:serial_number).grep(ActiveRecord::Validations::UniquenessValidator).sole
      allow(uniqueness).to receive(:validate_each)

      post("/api/v1/books", params: { serial_number: "123456", title: "T", author: "A" }.to_json, headers:)

      expect(response).to be_problem("validation-error", status: 422)
      expect(response.parsed_body["errors"]).to eq(
        [ { "pointer" => "/serial_number", "code" => "taken", "detail" => "has already been taken" } ]
      )
    end

    it "checks the title length after normalizing whitespace" do
      title = "#{"a" * 255}   "

      post("/api/v1/books", params: { serial_number: "123456", title:, author: "A" }.to_json, headers:)

      expect(response).to have_http_status(:created)
      expect(Book.last.title.length).to eq(255)
    end

    it "rejects a title longer than 255 characters as too_long" do
      post("/api/v1/books", params: { serial_number: "123456", title: "a" * 256, author: "A" }.to_json, headers:)

      expect(response.parsed_body["errors"]).to contain_exactly(include("pointer" => "/title", "code" => "too_long"))
    end
  end

  describe "query count" do
    it "does not grow with the number of books (no N+1)" do
      create_list(:book, 2, :borrowed)
      baseline = count_queries { get "/api/v1/books" }
      create_list(:book, 3, :borrowed)

      expect(count_queries { get "/api/v1/books" }).to eq(baseline)
    end

    it "does not grow with the length of the borrowing history" do
      book = create(:book)
      create(:borrowing, :returned, book:)
      baseline = count_queries { get "/api/v1/books/#{book.serial_number}" }
      create_list(:borrowing, 3, :returned, book:)

      expect(count_queries { get "/api/v1/books/#{book.serial_number}" }).to eq(baseline)
    end
  end
end
