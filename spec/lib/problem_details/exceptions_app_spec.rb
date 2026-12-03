RSpec.describe ProblemDetails::ExceptionsApp do
  def call(exception, method: "GET")
    env = Rack::MockRequest.env_for(
      "http://library.test/500",
      :method => method,
      "action_dispatch.exception" => exception,
      "action_dispatch.request_id" => "req-123",
      "ORIGINAL_FULLPATH" => "/api/v1/books"
    )
    described_class.call(env)
  end

  it "renders unhandled errors as a 500 problem without internals" do
    status, headers, body = call(RuntimeError.new("secret details"))

    expect(status).to eq(500)
    expect(headers["content-type"]).to eq("application/problem+json; charset=utf-8")
    expect(JSON.parse(body.join)).to eq(
      "type" => "internal-server-error",
      "title" => "Internal server error",
      "status" => 500,
      "instance" => "/api/v1/books",
      "request_id" => "req-123"
    )
  end

  it "uses the status of the mapped error" do
    status, = call(ActionController::RoutingError.new("No route"))
    expect(status).to eq(404)
  end

  it "sends no body for HEAD requests" do
    _, _, body = call(RuntimeError.new, method: "HEAD")
    expect(body).to be_empty
  end
end
