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
        required(:title).filled(:string)
        optional(:tags).array(:string)
      end
    end

    it "builds one entry per failing field, with a JSON Pointer and the predicate as code" do
      result = schema.call(serial_number: "12a", tags: [ "ok", 1 ])

      expect(described_class.from_dry_schema(result).errors).to contain_exactly(
        { pointer: "/serial_number", code: "format", detail: "is in invalid format" },
        { pointer: "/title", code: "key", detail: "is missing" },
        { pointer: "/tags/1", code: "str", detail: "must be a string" }
      )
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
