require "swagger_helper"

RSpec.describe "Borrowings" do
  path "/api/v1/borrowings" do
    get "Lists borrowings" do
      tags "Borrowings"
      description "Newest first, paginated."
      produces "application/json"
      parameter name: :active, in: :query, required: false, schema: { type: :boolean },
                description: "true: only books not yet returned, false: only returned ones. Omit for all."
      parameter "$ref" => "#/components/parameters/Page"
      parameter "$ref" => "#/components/parameters/Limit"

      let!(:active_borrowing) { create(:borrowing, borrowed_at: 1.day.ago) }
      let!(:returned_borrowing) { create(:borrowing, :returned, borrowed_at: 2.months.ago) }

      response "200", "borrowings, newest first" do
        schema type: :object,
               properties: {
                 borrowings: { type: :array, items: { "$ref" => "#/components/schemas/Borrowing" } },
                 meta: { "$ref" => "#/components/schemas/PaginationMeta" }
               },
               required: %w[borrowings meta]

        run_test! do
          expect(response.parsed_body["borrowings"].pluck("id")).to eq([ active_borrowing.id, returned_borrowing.id ])
          expect(response.parsed_body["meta"]).to include("count" => 2)
        end
      end

      problem_response "422", "validation-error", "invalid filter or pagination" do
        let(:active) { "maybe" }

        run_test! do
          expect(response.parsed_body["errors"]).to eq(
            [ { "pointer" => "/active", "code" => "invalid_type", "detail" => "must be boolean" } ]
          )
        end
      end
    end

    post "Borrows a book" do
      tags "Borrowings"
      description "Lends a book to a reader for 30 days. Email reminders go out 3 days before the due date and on it."
      consumes "application/json"
      produces "application/json"
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: {
          serial_number: { type: :string, pattern: "^[0-9]{6}$", example: "000001" },
          card_number: { type: :string, pattern: "^[0-9]{6}$", example: "100001" }
        },
        required: %w[serial_number card_number]
      }

      let(:book) { create(:book) }
      let(:reader) { create(:reader) }
      let(:body) { { serial_number: book.serial_number, card_number: reader.card_number } }

      response "201", "book borrowed" do
        schema type: :object, properties: { borrowing: { "$ref" => "#/components/schemas/Borrowing" } }, required: %w[borrowing]

        before { travel_to(Time.zone.parse("2026-12-04 10:00")) }

        run_test! do
          expect(response.parsed_body["borrowing"]).to include(
            "due_on" => "2027-01-03",
            "returned_at" => nil,
            "book" => include("serial_number" => book.serial_number),
            "reader" => include("card_number" => reader.card_number)
          )
          expect(book.reload).to be_borrowed
        end
      end

      problem_response "404", "not-found", "book or reader not found" do
        let(:body) { { serial_number: book.serial_number, card_number: "999999" } }

        run_test! do
          expect(response.parsed_body["detail"]).to eq("Reader not found.")
        end
      end

      problem_response "409", "book-already-borrowed", "book already borrowed" do
        before { create(:borrowing, book:) }

        run_test!
      end

      problem_response "400", "bad-request", "the body is not valid JSON" do
        let(:body) { RawJson.new('{"serial_number": ') }

        run_test!
      end

      problem_response "422", "validation-error", "invalid request body" do
        let(:body) { { serial_number: "1", card_number: 100_001 } }

        run_test! do
          expect(response.parsed_body["errors"].pluck("pointer", "code")).to contain_exactly(
            [ "/serial_number", "invalid" ], [ "/card_number", "invalid_type" ]
          )
        end
      end
    end
  end

  path "/api/v1/borrowings/{id}/return" do
    parameter name: :id, in: :path, schema: { type: :integer }

    patch "Returns a borrowed book" do
      tags "Borrowings"
      produces "application/json"

      let(:borrowing) { create(:borrowing) }
      let(:id) { borrowing.id }

      response "200", "book returned" do
        schema type: :object, properties: { borrowing: { "$ref" => "#/components/schemas/Borrowing" } }, required: %w[borrowing]

        run_test! do
          expect(response.parsed_body.dig("borrowing", "returned_at")).to be_present
          expect(borrowing.book.reload).not_to be_borrowed
        end
      end

      problem_response "404", "not-found", "borrowing not found" do
        let(:id) { 0 }

        run_test!
      end

      problem_response "409", "borrowing-already-returned", "already returned" do
        let(:borrowing) { create(:borrowing, :returned) }

        run_test!
      end

      problem_response "422", "validation-error", "id is not an integer" do
        let(:id) { "#{borrowing.id}abc" }

        run_test! do
          expect(response.parsed_body["errors"]).to eq(
            [ { "pointer" => "/id", "code" => "invalid_type", "detail" => "must be an integer" } ]
          )
          expect(borrowing.reload).to be_active
        end
      end
    end
  end

  describe "GET /api/v1/borrowings filter" do
    let!(:active_borrowing) { create(:borrowing, borrowed_at: 1.day.ago) }
    let!(:returned_borrowing) { create(:borrowing, :returned, borrowed_at: 2.months.ago) }

    it "lists only active borrowings with active=true" do
      get "/api/v1/borrowings", params: { active: true }

      expect(response.parsed_body["borrowings"].pluck("id")).to eq([ active_borrowing.id ])
    end

    it "lists only returned borrowings with active=false" do
      get "/api/v1/borrowings", params: { active: false }

      expect(response.parsed_body["borrowings"].pluck("id")).to eq([ returned_borrowing.id ])
    end
  end

  it "does not lend a deleted book" do
    book = create(:book, :discarded)

    post "/api/v1/borrowings", params: { serial_number: book.serial_number, card_number: create(:reader).card_number }.to_json,
                               headers: { "CONTENT_TYPE" => "application/json" }

    expect(response).to be_problem("not-found", status: 404)
    expect(response.parsed_body["detail"]).to eq("Book not found.")
    expect(book.borrowings).to be_empty
  end

  it "validates pagination together with the filter" do
    get "/api/v1/borrowings", params: { active: "maybe", limit: "abc" }

    expect(response).to be_problem("validation-error", status: 422)
    expect(response.parsed_body["errors"].pluck("pointer", "code")).to contain_exactly(
      [ "/active", "invalid_type" ], [ "/limit", "invalid_type" ]
    )
  end

  describe "query count" do
    it "does not grow with the number of borrowings (no N+1)" do
      create_list(:borrowing, 2)
      baseline = count_queries { get "/api/v1/borrowings" }
      create_list(:borrowing, 3)

      expect(count_queries { get "/api/v1/borrowings" }).to eq(baseline)
    end
  end
end
