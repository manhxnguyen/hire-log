## Rules for AI

## Project Tech Stack
- Web framework: Ruby on Rails
  - RSpec + FactoryBot for testing
  - Hotwire Turbo/Stimulus for speed and responsiveness
  - Daisy UI and TailwindCSS for styles
  - Font Awesome for icons
- Database: PostgreSQL
- Jobs: use default of Rails 8 (Solid Queue)
- Search: PostgreSQL full-text (`pg_search`) behind `Search::Applications`; Elasticsearch may replace it later
- Spec & plan: `docs/spec.en.md`, `docs/implementation-plan.en.md` (Vietnamese versions alongside)

## Project conventions

### Convention 1: Follow Rails Conventions
- Follow Rails conventions (the current version in the `Gemfile`)
- Use rails generators to make changes to the databases (and then edit the files after)
- Use Ruby >= 4.0.10 syntax
- Prefer string interpolation over concatenation
- Use double quotes only when interpolation is needed

### Convention 2: Service Objects and Concerns
- Follow the "skinny controller, fat models" convention.
- When controllers are large, look for opportunities to move logic into models
- Organize chunks of business logic in models into Rails concerns and Service Objects (using the command pattern).
- Use concerns for shared functionality and service objects for encapsulating related business logic.

### Convention 3: Prefer server-side solutions over client-side solutions
- When possible, leverage Turbo over complex, JS-driven client-side solutions.
- When writing a client-side solution, use Stimulus controllers.

### Convention 4: Performance Guidelines
- Use query optimization
- Implement caching where appropriate
- Use background jobs for heavy tasks
- Add database indexes
- Monitor N+1 queries
- Use bulk operations when possible

### Convention 5: Security
- Follow `docs/spec.en.md` §6.1 for every input: treat all input (forms, URLs, pasted text, fetched pages, LLM output) as untrusted.
- Only Active Record / bound parameters for SQL; allowlist sort/filter params.
- Never use `html_safe` / `raw` on user or fetched content; Markdown is rendered with raw HTML disabled and sanitized.
- Scope every query through `Current.user`; never accept `user_id` from params.
- Add security specs for every new input.

### Convention 6: i18n
- Every UI string goes through `t(...)` with keys in both `en` and `vi`.
- Job data (titles, JD, parsed fields) stays in English and is never translated.

## Code Style Guidelines

### 1. Database Conventions
  - Include foreign key constraints
  - Add appropriate indexes
  - Use references for associations

### 2. Example Model Structure
  class User < ApplicationRecord
    # Constants first
    ROLES = %w[admin moderator user].freeze

    # Associations
    belongs_to :organization
    has_many :posts, dependent: :destroy

    # Validations
    validates :name, presence: true
    validates :email, uniqueness: true

    # Scopes
    scope :active, -> { where(status: 'active') }

    # Class methods
    def self.find_by_credentials(credentials)
      find_by(email: credentials[:email])
    end

    # Instance methods
    def full_name
      "#{first_name} #{last_name}"
    end
  end

### 3. Testing Conventions
  - Use RSpec for testing
  - Use factories with FactoryBot
  - Write descriptive test cases
  - Test happy and sad paths
  - Ignore spec type while describing Rspec
  - Ignore `require 'rails_helper'
  - Don't mock attributes or methods of the testing subject

### 3. Example Test Pattern
  RSpec.describe User do
    describe 'validations' do
      it { should validate_presence_of(:name) }
      it { should validate_uniqueness_of(:email) }
    end

    describe '#full_name' do
      it 'returns the combined first and last name' do
        user = create(:user, first_name: 'John', last_name: 'Doe')
        expect(user.full_name).to eq('John Doe')
      end
    end
  end