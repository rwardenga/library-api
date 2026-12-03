RSpec.describe ApiError do
  describe ".problem" do
    let(:error_class) do
      Class.new(described_class) { problem type: "spec-error", status: :conflict }
    end

    it "declares the type and status" do
      expect(error_class.new).to have_attributes(type: "spec-error", status: 409)
    end

    it "falls back to the HTTP status phrase when no title is translated" do
      expect(error_class.new.title).to eq("Conflict")
    end
  end

  describe "generic problem types" do
    {
      ApiError::BadRequest => [ "bad-request", 400, "Bad request" ],
      ApiError::NotFound => [ "not-found", 404, "Resource not found" ],
      ApiError::Conflict => [ "conflict", 409, "Conflict" ],
      ApiError::ValidationFailed => [ "validation-error", 422, "Validation failed" ],
      ApiError::InternalServerError => [ "internal-server-error", 500, "Internal server error" ]
    }.each do |error_class, (type, status, title)|
      it "#{error_class} is a #{status} #{type} titled #{title.inspect}" do
        expect(error_class.new).to have_attributes(type:, status:, title:)
      end
    end
  end

  describe "#initialize" do
    it "uses the detail as the exception message" do
      expect(ApiError::NotFound.new("Book not found.").message).to eq("Book not found.")
    end

    it "uses the title as the message when there is no detail" do
      expect(ApiError::NotFound.new.message).to eq("Resource not found")
    end
  end

  describe "about:blank" do
    subject(:error) { described_class.new(status: :method_not_allowed) }

    it "reports any status with its HTTP phrase as the title" do
      expect(error).to have_attributes(type: "about:blank", status: 405, title: "Method Not Allowed")
      expect(error).to be_blank_type
    end
  end

  describe ".from_exception" do
    def convert(exception) = described_class.from_exception(exception)

    it "returns ApiErrors unchanged" do
      error = ApiError::Conflict.new
      expect(convert(error)).to be(error)
    end

    it "maps RecordNotFound to not-found, naming the model" do
      expect(convert(ActiveRecord::RecordNotFound.new("x", "Book")))
        .to be_a(ApiError::NotFound).and have_attributes(detail: "Book not found.")
    end

    it "maps RecordInvalid to validation-error with field errors" do
      record = Class.new do
        include ActiveModel::Model
        def self.name = "Thing"
        attr_accessor :name
        validates :name, presence: true
      end.new
      record.validate

      error = convert(ActiveRecord::RecordInvalid.new(record))
      expect(error).to be_a(ApiError::ValidationFailed)
      expect(error.errors).to contain_exactly(pointer: "/name", code: "blank", detail: "can't be blank")
    end

    it "maps RecordNotUnique to conflict" do
      expect(convert(ActiveRecord::RecordNotUnique.new)).to be_a(ApiError::Conflict)
    end

    it "maps an unparsable body to bad-request" do
      expect(convert(ActionDispatch::Http::Parameters::ParseError.new("unexpected token")))
        .to be_a(ApiError::BadRequest).and have_attributes(detail: "The request body is not valid JSON.")
    end

    it "maps a missing parameter to bad-request" do
      expect(convert(ActionController::ParameterMissing.new(:book)))
        .to be_a(ApiError::BadRequest).and have_attributes(detail: "Required parameter is missing: book.")
    end

    it "maps routing errors by their Rails status" do
      expect(convert(ActionController::RoutingError.new("nope"))).to be_a(ApiError::NotFound)
    end

    it "uses about:blank for statuses without a dedicated type" do
      expect(convert(ActionController::UnknownHttpMethod.new)).to have_attributes(type: "about:blank", status: 405)
    end

    it "maps unknown exceptions to internal-server-error without leaking the message" do
      error = convert(RuntimeError.new("secret details"))
      expect(error).to be_a(ApiError::InternalServerError).and have_attributes(detail: nil)
    end
  end
end
