# Validates request input against a dry-schema contract (shape, types, formats).
# Returns only the keys the contract declares, so it also acts as the allowlist
# for mass assignment (in place of strong parameters).
module ContractValidation
  private

  def validate!(contract)
    result = contract.call(params.to_unsafe_h)
    raise ApiError::ValidationFailed.from_dry_schema(result) if result.failure?

    result.to_h
  end
end
