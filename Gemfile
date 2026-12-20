source "https://rubygems.org"

# Match Fizzy's locked Rails 8.2 alpha revision.
gem "rails", github: "rails/rails", ref: "439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 2.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.22"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.2"
gem "ruby-vips", require: false

# Isolate SaaS attachment processing in an unprivileged sibling container.
gem "activestorage-hotcell-client", "0.6.0"
gem "yabeda-hotcell", "0.6.0", require: false

# Store production Active Storage uploads in S3-compatible object storage
gem "aws-sdk-s3", require: false

# ViewComponent for building reusable UI components
gem "view_component"

# Modern rich text editor built on Lexical
gem "lexxy", "~> 1.0"

# Markdown rendering for legal pages
gem "redcarpet"

# Syntax highlighting for code blocks
gem "rouge"

gem "stripe", "~> 20.1"

# Error tracking
gem "sentry-ruby"
gem "sentry-rails"

# Monitoring (Prometheus metrics, SaaS only at runtime).
# All require: false — loaded explicitly in config/initializers/yabeda.rb
# to avoid hooking into ActionCable/ActiveJob during test/CI boot.
gem "yabeda", require: false
gem "yabeda-rails", require: false
gem "yabeda-actioncable", require: false
gem "yabeda-activejob", require: false
gem "yabeda-gc", require: false
gem "yabeda-http_requests", require: false
gem "yabeda-prometheus-mmap", require: false
gem "yabeda-puma-plugin", require: false
gem "prometheus-client-mmap", "~> 1.7", require: false
gem "webrick", require: false
gem "gvltools", require: false

# CSV export (required explicitly since Ruby 3.4)
gem "csv"

# Excel export
# Upstream Marcel 2 support required by Rails 8.2; not yet released on RubyGems.
gem "caxlsx", github: "caxlsx/caxlsx", ref: "ef607a93dcedb37f2704e8e549bc59b62f633ea7"

# HTTP client for external integrations (Jira, etc.)
gem "faraday", "~> 2.0"

# Operations
gem "autotuner"
gem "mission_control-jobs"


group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
  gem "dotenv", groups: [ :development, :test ]

  # N+1 query detection [https://github.com/charkost/prosopite]
  gem "prosopite"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
  gem "hotwire-spark"
  gem "openssl"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
  # Mocking and stubbing library
  gem "mocha"
  # Keep the existing Minitest 6 test suite.
  gem "minitest", "~> 6.0"
end
