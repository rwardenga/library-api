RSpec.describe "Unknown routes" do
  it "responds with a not-found problem" do
    get "/nope"

    expect(response).to be_problem("not-found", status: 404)
    expect(response.parsed_body).to include("instance" => "/nope", "request_id" => response.headers["X-Request-Id"])
  end
end
