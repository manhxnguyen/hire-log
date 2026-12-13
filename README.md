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

## Google sign-in (development)

1. In Google Cloud Console, create an OAuth client of type **Web application** with the redirect URI
   `http://localhost:3000/auth/google_oauth2/callback`, and add your Gmail as a test user.
2. Store the client in the development credentials (the key `config/credentials/development.key` stays local):

   ```bash
   EDITOR=nano bin/rails credentials:edit --environment development
   ```

   ```yaml
   google:
     client_id: ...apps.googleusercontent.com
     client_secret: ...
   ```

3. Open the app at `http://localhost:3000`, not `127.0.0.1`. Google treats them as different origins.

Emails sent in development (e.g. password reset) can be read at http://localhost:3000/letter_opener.

## Checks

```bash
bin/ci           # RuboCop, bundler-audit, importmap audit, Brakeman, RSpec (incl. i18n)
bundle exec rspec
```
