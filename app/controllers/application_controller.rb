class ApplicationController < ActionController::API
  include ProblemRendering
  include ContractValidation
  include Pagination
end
