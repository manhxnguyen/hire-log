# Hirelog

Job application tracker: paste a job URL and Hirelog saves the application and fills in the details for you.

- Spec: [docs/spec.en.md](docs/spec.en.md) · [docs/spec.vi.md](docs/spec.vi.md)
- Implementation plan: [docs/implementation-plan.en.md](docs/implementation-plan.en.md) · [docs/implementation-plan.vi.md](docs/implementation-plan.vi.md)
- Conventions: [rules.md](rules.md)

## Requirements

- Ruby 4.0.10 (see `.ruby-version`)
- Docker, for PostgreSQL 19
- Google Chrome (for system specs)

## Setup

1. Start PostgreSQL. The database settings come from ENV; the defaults match this container (see `.env.example`).

   ```bash
   docker run -d --name postgres19 -p 5432:5432 -e POSTGRES_USER=root -e POSTGRES_PASSWORD=postgres \
     -v postgres19:/var/lib/postgresql postgres:19-alpine
   docker start postgres19   # later, when it is not running
   ```

2. Get the key of the development credentials, `config/credentials/development.key`, from a colleague. It is never committed.
   Without it, make your own credentials: delete `config/credentials/development.yml.enc`, then

   ```bash
   bin/rails db:encryption:init                             # prints the keys that protect users' Claude API keys
   EDITOR=nano bin/rails credentials:edit --environment development   # paste them here
   ```

3. Install and start:

   ```bash
   bin/setup        # install gems, prepare the database, start the server
   bin/dev          # later: run the web server and the Tailwind watcher
   ```

4. Open http://localhost:3000 and sign up. To read job pages that are not on a supported job board, add your own
   Claude API key in Settings.

## Demo data

```bash
bin/rails demo:create   # demo@example.com / demo-password-123 with 1,000 made-up applications; starts over each time
bin/rails demo:delete
```

Only for development: the password is public, so the task refuses to run in production.

## Google sign-in (development)

Optional: email and password work without it.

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
bin/ci           # everything GitHub Actions runs: RuboCop, bundler-audit, importmap audit, Brakeman, RSpec
bundle exec rspec
```

`bin/ci` also clears the files in `log/` and `tmp/`.
