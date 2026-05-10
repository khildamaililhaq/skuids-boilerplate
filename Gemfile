source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.1"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]

gem "image_processing", "~> 1.2"
gem "aws-sdk-s3", require: false
gem "devise", "~> 4.9"
gem "devise-jwt"
gem "kaminari", "~> 1.2"
gem "ransack", "~> 4.4"
gem "view_component", "~> 4.1"
gem "pundit", "~> 2.5"
gem "discard", "~> 1.4"
gem "paper_trail", "~> 17.0"
gem "redis", "~> 5.4"
gem "sidekiq", "~> 8.1"
gem "rack-cors", "~> 3.0"
gem "dry-initializer", "~> 3.2"
gem "dry-monads"
gem "plutus", "~> 0.18"  # Double-entry accounting ledger
gem "sidekiq-cron", "~> 2.3"
gem "simple_form", "~> 5.4"
gem "request_store", "~> 1.7"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
  gem "simplecov", require: false
  gem "rspec-rails", "~> 8.0"
  gem "factory_bot_rails", "~> 6.4"
  gem "shoulda-matchers", "~> 6.0"
  gem "faker", "~> 3.5"
  gem "byebug", "~> 13.0"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
  gem "bullet", "~> 8.1"
end

gem "rolify", "~> 6.0"
gem "active_model_serializers", "~> 0.10.16"

gem "rswag", "~> 2.17"
gem "dotenv", "~> 3.2"

gem "rqrcode", "~> 2.2"
gem "wicked_pdf", "~> 2.8"
gem "wkhtmltopdf-binary", "~> 0.12.6"
gem "caxlsx_rails", "~> 0.6"

gem "geocoder", "~> 1.8"

gem "rails-controller-testing", "~> 1.0", group: :test
