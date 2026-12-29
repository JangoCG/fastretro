# Run using bin/ci

SYSTEM_TEST_ENV = "PARALLEL_WORKERS=1" # system tests can't run reliably in parallel

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"

  step "Security: Gem audit", "bin/bundler-audit check --update"
  step "Security: Importmap audit", "bin/importmap audit"
  step "Security: npm audit", "npm audit"
  step "Security: Brakeman audit", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error --skip-files fizzy/"
  step "Security: Gitleaks audit", "bin/gitleaks-audit"

  step "Tests: Rails", "bin/rails test"
  step "Tests: System", "#{SYSTEM_TEST_ENV} bin/rails test:system"
  step "Tests: Seeds", "env RAILS_ENV=test bin/rails db:seed:replant"

  step "Tests: JS", "npm install --silent --no-audit --no-fund && npm test"
end
