RSpec.describe ApiError::ValidationFailed do
  it "is a 422 validation-error with a default detail" do
    expect(described_class.new).to have_attributes(
      type: "validation-error", status: 422, detail: "The request contains invalid data.", errors: []
    )
  end

  it "exposes errors as an extension member" do
    errors = [ { pointer: "/title", code: "blank", detail: "can't be blank" } ]
    expect(described_class.new(errors:).extensions).to eq(errors:)
  end

  describe ".from_dry_schema" do
    def errors_for(contract, input) = described_class.from_dry_schema(contract.call(input)).errors

    it "builds one entry per failing field, with a JSON Pointer, a code and the message" do
      expect(errors_for(Books::CreateContract, { "serial_number" => "12a", "title" => 1 })).to contain_exactly(
        { pointer: "/serial_number", code: "invalid", detail: "is in invalid format" },
        { pointer: "/title", code: "invalid_type", detail: "must be a string" },
        { pointer: "/author", code: "missing", detail: "is missing" }
      )
    end

    it "translates filled? to blank" do
      expect(errors_for(Books::CreateContract, { "serial_number" => "123456", "title" => "T", "author" => "" }))
        .to contain_exactly(include(pointer: "/author", code: "blank"))
    end

    it "translates comparison predicates to Rails numericality types" do
      expect(errors_for(PaginationContract, { "page" => "0", "limit" => "101" }).pluck(:pointer, :code)).to contain_exactly(
        [ "/page", "greater_than_or_equal_to" ], [ "/limit", "less_than_or_equal_to" ]
      )
    end

    # No contract of ours has nested input or an unmapped predicate yet, so these
    # use a deliberately artificial schema.
    it "points into nested input, and passes unknown predicates through without the question mark" do
      schema = Dry::Schema.JSON do
        required(:values).array(:string)
        required(:number).filled(:integer, :even?)
      end

      expect(errors_for(schema, { "values" => [ "ok", 1 ], "number" => 3 }).pluck(:pointer, :code)).to contain_exactly(
        [ "/values/1", "invalid_type" ], [ "/number", "even" ]
      )
    end
  end

  describe ".from_active_model" do
    it "uses the attribute as pointer and the error type as code" do
      book = Book.new(serial_number: "12a", title: "", author: "A")
      book.validate

      expect(described_class.from_active_model(book.errors).errors).to contain_exactly(
        { pointer: "/serial_number", code: "invalid", detail: "is invalid" },
        { pointer: "/title", code: "blank", detail: "can't be blank" }
      )
    end
  end
end
