# Anonymous controller: checks that errors raised in any controller action
# are rendered as problem details.
RSpec.describe ApplicationController do
  controller do
    def index
      raise error_to_raise
    end

    private

    def error_to_raise
      case params[:error]
      when "api" then ApiError::Conflict.new("Already taken.")
      when "not_found" then ActiveRecord::RecordNotFound.new("x", "Book")
      when "param_missing" then ActionController::ParameterMissing.new(:book)
      when "parse" then ActionDispatch::Http::Parameters::ParseError.new("unexpected token")
      when "unique" then ActiveRecord::RecordNotUnique.new
      end
    end
  end

  {
    "api" => [ "conflict", 409 ],
    "not_found" => [ "not-found", 404 ],
    "param_missing" => [ "bad-request", 400 ],
    "parse" => [ "bad-request", 400 ],
    "unique" => [ "conflict", 409 ]
  }.each do |error, (type, status)|
    it "renders #{error} errors as a #{status} #{type} problem" do
      get :index, params: { error: }

      expect(response).to be_problem(type, status:)
    end
  end

  it "includes the detail of the raised error" do
    get :index, params: { error: "api" }

    expect(response.parsed_body["detail"]).to eq("Already taken.")
  end
end
