RSpec.describe ProblemDetails::Document do
  let(:request) do
    ActionDispatch::Request.new(
      Rack::MockRequest.env_for("http://library.test/api/v1/books?page=2", "action_dispatch.request_id" => "req-123")
    )
  end

  def document_for(error) = described_class.from_error(error, request:).as_json

  it "renders the standard members, with the request path as instance" do
    expect(document_for(ApiError::NotFound.new("Book not found."))).to eq(
      "type" => "not-found",
      "title" => "Resource not found",
      "status" => 404,
      "detail" => "Book not found.",
      "instance" => "/api/v1/books",
      "request_id" => "req-123"
    )
  end

  it "omits detail when there is none" do
    expect(document_for(ApiError::InternalServerError.new)).not_to have_key("detail")
  end

  it "merges extension members at the top level" do
    errors = [ { pointer: "/title", code: "blank", detail: "can't be blank" } ]

    expect(document_for(ApiError::ValidationFailed.new(errors:))["errors"])
      .to eq([ { "pointer" => "/title", "code" => "blank", "detail" => "can't be blank" } ])
  end

  it "keeps about:blank as the type" do
    expect(document_for(ApiError.new(status: 405))).to include("type" => "about:blank", "title" => "Method Not Allowed")
  end
end
