# Hirelog

Job application tracker: paste a job URL and Hirelog saves the application and fills in the details for you.

- Spec: [docs/spec.en.md](docs/spec.en.md) · [docs/spec.vi.md](docs/spec.vi.md)
- Implementation plan: [docs/implementation-plan.en.md](docs/implementation-plan.en.md) · [docs/implementation-plan.vi.md](docs/implementation-plan.vi.md)
- Conventions: [rules.md](rules.md)

## Requirements

- Ruby 4.0.10 (see `.ruby-version`)
- PostgreSQL 19, e.g. Docker `postgres:19-alpine` (user `root`, password `postgres`, port 5432)
- Google Chrome (for system specs)

Database settings come from ENV, with defaults that match the Docker container (see `.env.example`).

## Setup

```bash
bin/setup        # install gems, prepare the database, start the server
bin/dev          # run the web server and the Tailwind watcher
```

## Checks

```bash
bin/ci           # RuboCop, bundler-audit, importmap audit, Brakeman, RSpec (incl. i18n)
bundle exec rspec
```
