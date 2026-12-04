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
    let(:schema) do
      Dry::Schema.Params do
        required(:serial_number).filled(:string, format?: /\A\d{6}\z/)
        required(:title).filled(:string, max_size?: 5)
        required(:author).filled(:string)
        optional(:tags).array(:string)
        optional(:copies).filled(:integer, gt?: 0)
        optional(:shelf).filled(:integer, :even?)
      end
    end

    it "builds one entry per failing field, with a JSON Pointer to it" do
      result = schema.call(serial_number: "12a", title: "Too long", tags: [ "ok", 1 ])

      expect(described_class.from_dry_schema(result).errors).to contain_exactly(
        { pointer: "/serial_number", code: "invalid", detail: "is in invalid format" },
        { pointer: "/title", code: "too_long", detail: "size cannot be greater than 5" },
        { pointer: "/author", code: "missing", detail: "is missing" },
        { pointer: "/tags/1", code: "invalid_type", detail: "must be a string" }
      )
    end

    it "translates predicates to the Rails error vocabulary" do
      errors = described_class.from_dry_schema(schema.call(serial_number: "", title: 1, author: "x")).errors

      expect(errors.to_h { |e| [ e[:pointer], e[:code] ] }).to eq("/serial_number" => "blank", "/title" => "invalid_type")
    end

    it "translates comparison predicates to Rails numericality types" do
      result = schema.call(serial_number: "123456", title: "ok", author: "x", copies: 0)

      expect(described_class.from_dry_schema(result).errors).to contain_exactly(include(pointer: "/copies", code: "greater_than"))
    end

    it "passes unknown predicates through, without the question mark" do
      result = schema.call(serial_number: "123456", title: "ok", author: "x", shelf: 3)

      expect(described_class.from_dry_schema(result).errors).to contain_exactly(include(pointer: "/shelf", code: "even"))
    end
  end

  describe ".from_active_model" do
    it "uses the attribute as pointer and the error type as code" do
      record = Class.new do
        include ActiveModel::Model
        def self.name = "Book"
        attr_accessor :serial_number
      end.new
      record.errors.add(:serial_number, :taken, message: "has already been taken")

      expect(described_class.from_active_model(record.errors).errors).to eq(
        [ { pointer: "/serial_number", code: "taken", detail: "has already been taken" } ]
      )
    end
  end
end
