source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.7"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapter for Active Job
gem "solid_queue"

# JSON serialization
gem "alba", "~> 4.0"
# Input validation contracts
gem "dry-schema", "~> 1.17"
# Pagination
gem "pagy", "~> 43.8"
# OpenAPI docs served with Swagger UI
gem "rswag-api", "~> 2.17"
gem "rswag-ui", "~> 2.17"
# rswag-ui needs it, but it is no longer a default gem since Ruby 4.0
gem "ostruct"
# Catch unsafe migrations
gem "strong_migrations", "~> 2.8"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Use Rack CORS for handling Cross-Origin Resource Sharing (CORS), making cross-origin Ajax possible
# gem "rack-cors"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
  gem "rubocop-factory_bot", require: false

  gem "rspec-rails", "~> 8.1"
  gem "rswag-specs", "~> 2.17"
  gem "factory_bot_rails", "~> 6.5"
  gem "faker", "~> 3.8"
end

group :test do
  gem "shoulda-matchers", "~> 8.0"
end
