source 'https://rubygems.org'

ruby '>= 4.0.10'

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.1.4', '>= 8.1.4.1'
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem 'propshaft'
# Use postgresql as the database for Active Record
gem 'pg', '~> 1.1'
# Use the Puma web server [https://github.com/puma/puma]
gem 'puma', '>= 5.0'
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem 'importmap-rails'
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem 'turbo-rails'
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem 'stimulus-rails'
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem 'tailwindcss-rails'

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem 'bcrypt', '~> 3.1.7'

# Google sign-in; POST-only request phase with CSRF check
gem 'omniauth', '~> 2.4'
gem 'omniauth-google-oauth2', '~> 1.2'
gem 'omniauth-rails_csrf_protection', '~> 2.0'

# Claude API (official SDK); each user brings their own key
gem 'anthropic', '~> 2.25'

# Markdown notes (raw HTML disabled, then sanitized)
gem 'commonmarker', '~> 3.1'

# Job descriptions from job boards: HTML → Markdown
gem 'reverse_markdown', '~> 3.1'

# Exports: CSV and PDF of the filtered list, ZIP of everything
gem 'csv', '~> 3.3'
gem 'prawn', '~> 2.5'
gem 'prawn-table', '~> 0.2.2'
gem 'rubyzip', '~> 3.7', require: 'zip' # full data export

# Full-text search in PostgreSQL (Search::Applications)
gem 'pg_search', '~> 2.4'

# Fetches job pages without letting a URL reach private networks (SafeFetcher)
gem 'ssrf_filter', '~> 1.6'

# Pagination
gem 'pagy', '~> 43.8'

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem 'solid_cache'
gem 'solid_queue'
gem 'solid_cable'

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem 'kamal', require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem 'thruster', require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem 'debug', platforms: %i[ mri windows ], require: 'debug/prelude'

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem 'bundler-audit', require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem 'brakeman', require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem 'rubocop-rails-omakase', require: false

  # Testing [https://rspec.info]
  gem 'rspec-rails', '~> 8.1'
  gem 'factory_bot_rails', '~> 6.5'
  gem 'faker', '~> 3.8'

  # N+1 query detection [https://github.com/flyerhzm/bullet]
  gem 'bullet', '~> 8.3'

  # Missing/unused translation keys [https://github.com/glebm/i18n-tasks]
  gem 'i18n-tasks', '~> 1.3', require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console'

  # Preview emails in the browser at /letter_opener [https://github.com/fgrehm/letter_opener_web]
  gem 'letter_opener_web', '~> 3.0'
end

group :test do
  # Off until CVE-2026-159134 is fixed in a release (> 2.17.0); spec/services/exports/pdf_spec.rb needs it.
  # gem 'pdf-reader', '~> 2.17' # text of generated PDFs

  gem 'shoulda-matchers', '~> 8.0'
  gem 'capybara', '~> 3.40'
  gem 'cuprite', '~> 1.0'
  gem 'webmock', '~> 5.1'
  gem 'vcr', '~> 6.4'
end

gem 'rails-i18n', '~> 8.1'
