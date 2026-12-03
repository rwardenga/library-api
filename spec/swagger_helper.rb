require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_format = :yaml
  config.openapi_specs = {
    "v1/openapi.yaml" => {
      openapi: "3.0.3",
      info: {
        title: "Library API",
        version: "v1",
        description: "API for library staff to manage books and their borrowings."
      },
      servers: [ { url: "http://localhost:3000" } ],
      paths: {},
      components: { schemas: {} }
    }
  }
end
