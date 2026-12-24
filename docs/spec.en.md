# Hirelog — v1 Specification

> Status: **Draft for approval** · Date: 2026-12-13 · Vietnamese version: [spec.vi.md](spec.vi.md)
> Source documents: [requirements.md](../requirements.md), [rules.md](../rules.md), [pull_request_template.md](../pull_request_template.md)

---

## 1. Product

**Hirelog** is a multi-user job application tracker. A job seeker pastes a job posting URL, and Hirelog saves the application immediately. It then fills in the details (title, company, JD, location type, salary…) in the background, using public ATS APIs and an LLM. Users track each application through a status pipeline (table + Kanban), record interview rounds, contacts and companies, search everything, and export filtered lists to CSV/PDF.

**Users:** individuals who are actively job hunting. Each user sees **only their own data**.

**The single most important thing:** pasting a URL creates a correct, complete application with almost no manual typing.

### 1.1 In scope (v1)

| Area | Included |
|---|---|
| Auth | Email/password (Rails 8 authentication generator) + Google OAuth; password reset; account deletion; full data export |
| Applications | CRUD, paste-URL auto-import, status pipeline with history, filters, duplicate URL detection |
| Kanban | Drag-and-drop between statuses, respects the active filters |
| Interview rounds | CRUD per application, interviewers linked to Contacts, notes/feedback |
| Companies | Per-user, auto-created or matched from imported jobs, rating, notes |
| Contacts | Reusable people (HR, referrer, interviewer) linked to applications and rounds |
| Search | Full-text search (PostgreSQL) over title, company, JD, notes, behind a swappable search service |
| Export | CSV and PDF of the **currently filtered** list; the PDF includes interview round details |
| Dashboard | Count by status, interview success rate, total offers, upcoming interviews |
| LLM | Per-user Claude API key (encrypted), user-configurable daily limit, usage log |
| UI | English + Vietnamese (user selectable), light/dark mode, DaisyUI + Tailwind + Font Awesome |
| Ops | Runs locally; GitHub Actions CI (Mission Control – Jobs comes with the deployment) |

### 1.2 Out of scope (v1) → v2 candidates

- Interview reminders (email / `.ics`). v1 only shows "Upcoming interviews" on the dashboard.
- Browser extension / bookmarklet for full LinkedIn import.
- Admin panel, other roles, per-user admin-set caps (use the Rails console instead).
- Shared/global company database.
- Elasticsearch (the search service is designed so it can be swapped in).
- Production deployment (Kamal 2 + Cloudflare; planned separately).
- Customizable Kanban columns, custom statuses.
- Monetization.

---

## 2. Tech stack (versions verified 2026-12-13)

| Layer | Choice | Version |
|---|---|---|
| Language | Ruby | **4.0.10** (latest stable; 4.1 is preview only). Minimum supported: `>= 4.0.10` |
| Framework | Ruby on Rails | **8.1.4.1** |
| Database | PostgreSQL | **19.0** (latest), run locally via Docker (`postgres:19-alpine`) |
| Jobs | Solid Queue (Rails 8 default) | 1.7.2 |
| Cache / Cable | Solid Cache / Solid Cable (Rails 8 default) | latest |
| Frontend | Hotwire Turbo + Stimulus, Importmap | Rails 8.1 defaults |
| CSS | Tailwind CSS via `tailwindcss-rails` | Tailwind 4.3.x / gem 4.7.0 |
| UI kit | DaisyUI | **5.8.3** |
| Icons | Font Awesome Free | **7.3.1** |
| Drag & drop | SortableJS (wrapped in a Stimulus controller) | 1.15.7 |
| Search | `pg_search` (tsvector + GIN) | 2.4.0 |
| OAuth | `omniauth-google-oauth2` | 1.2.3 |
| LLM | Official `anthropic` gem, model **Claude Haiku 5.5** (`claude-haiku-5-5`) | 2.20.0 |
| PDF | Prawn (+ prawn-table) | 2.5.0 |
| Job UI | `mission_control-jobs` | 1.3.1 |
| Tests | RSpec, FactoryBot, Shoulda Matchers, Capybara, WebMock + VCR | rspec-rails 8.1.0 |
| Quality | RuboCop (rails-omakase), Brakeman, bundler-audit | latest |
| Deploy (later) | Kamal 2 | 2.12.0 |

> `rules.md` says "Use Ruby 3.x syntax". It will be updated to **"Use Ruby >= 4.0.10 syntax"**.
>
> **Version policy (decided):** all versions are pinned. Major/minor upgrades (e.g. DaisyUI 6, Rails 8.2) happen deliberately in a dedicated PR, never mixed into feature work.

---

## 3. Core user journeys

### 3.1 First-time user
1. Lands on the sign-in page and signs up with email/password or Google.
2. Sees an empty dashboard with a big **"Paste a job URL"** input and a hint to add a Claude API key in Settings.
3. Pastes a Greenhouse link. Even without a key, the application is created and filled from the public ATS API. **This is the "aha" moment.**

### 3.2 Paste a URL (primary flow)
1. User pastes a URL into the global input (header) or the "New application" page.
2. The server normalizes the URL (strip tracking params) and checks for a duplicate **for this user**. If one exists, it redirects to the existing application with a flash warning, and nothing is created.
3. It creates an `Application` with `source_url`, status `wishlist`, and `extraction_status: pending`, then redirects to the application page (or prepends a card in the list/Kanban).
4. `JobExtractionJob` runs (Solid Queue):
   1. **ATS adapter** (no key needed): public JSON APIs of Greenhouse and Lever, and the data inside Ashby job pages.
   2. Otherwise, **fetch the HTML** (SSRF-safe) and read the JSON-LD `JobPosting` if present.
   3. If the user has a key and quota left, send the page content to **Claude Haiku 5.5** whenever ATS/JSON-LD leave a field open, using tool use/structured output, to produce normalized fields. ATS/JSON-LD data is passed as hints.
   4. Find or create the `Company` (normalized name or website domain), and write the fields. Do **not** overwrite fields the user already edited.
5. The page updates live via a Turbo Stream broadcast. The badge shows **Processing → Done**, **Needs review** (partial) or **Failed** (with a reason and a "Retry" button).
6. **LinkedIn (v1: manual paste):** whatever the server can fetch (usually title/company) is saved, and the application is marked "Needs review". The user copies the JD text from LinkedIn and pastes it into a **"Paste job description"** box. If the user has a key and quota left, the pasted text goes through the same LLM extractor to fill the remaining fields. Otherwise it is just saved as the description. This "paste JD text" box is available for any application, not only LinkedIn.
7. **Unreadable sites (blocked or JavaScript-only):** the extractor detects them (HTTP 401/403/429, captcha/bot-wall pages, or almost no text after stripping scripts). The application is marked `needs_review` with a specific reason, e.g. *"This site couldn't be read automatically (blocked / requires JavaScript). Please paste the job description manually."* The notice shows as a Turbo Stream flash and a badge on the card, and the **"Paste job description"** box opens directly from it. These applications can also be found with a "Needs manual import" filter.
8. **Language of job data:** all parsed job data (title, description, fields) is stored **in English**. The LLM is instructed to output English, and JD content is **never translated**. Only the UI (labels, buttons, enum names) is bilingual.

### 3.3 Track progress
- **Table view:** sortable/filterable list; filters are status, company, employment type, location type, source, and a date range.
- **Kanban view:** columns `Wishlist · Applied · Screening · Interviewing · Offer · Accepted · Closed`. Dropping a card on **Closed** asks for `Rejected / Withdrawn / Ghosted`. Each move PATCHes the status and writes a `StatusChange`.
- **Date filter:** defaults to **last 30 days**. The user picks the basis:
  - **Applied date** (default): `COALESCE(applied_at, created_at)`
  - **Last activity**: `last_activity_at` (updated on any status change, round, or edit)
  - The same filters apply to the table, Kanban and exports.

### 3.4 Interview rounds
From an application, the user adds rounds (name/number, date-time, type, interviewers → Contacts, notes/feedback, outcome). The dashboard lists upcoming rounds.

### 3.5 Search
A global search box queries title, company name, JD and notes (pg_search, ranked) and combines with the filters.

### 3.6 Export
"Export CSV" or "Export PDF" exports **exactly the current filtered list** (default last 30 days; "All" exports everything). The PDF is a table of applications, each followed by its interview rounds. **Every export runs as a background job**: the UI shows "Preparing…", which turns into a download link when ready. Files are deleted after 24 hours. The CSV leaves out the job description, which is too long for a spreadsheet cell.

### 3.7 Settings
Language (EN/VI), theme (light/dark/system), Claude API key (masked, e.g. `sk-ant-…abcd`), daily LLM limit (default 50), usage today, **Export all my data** (JSON/CSV zip), **Delete account**.

---

## 4. Data model

All user-owned tables carry `user_id` (FK, indexed). Every query is scoped through `Current.user`.

| Entity | Key fields | Notes |
|---|---|---|
| **User** | email (unique, citext), password_digest, name, locale (`en`/`vi`), theme, `anthropic_api_key` (**encrypted**), `llm_daily_limit` (int, default 50) | has_many sessions, identities, applications, companies, contacts |
| **Session** | user_id, ip_address, user_agent | Rails 8 auth generator |
| **Identity** | user_id, provider, uid (unique per provider) | OAuth links; a Google email matching an existing user links to that account |
| **Company** | user_id, name, normalized_name, website, domain, location, company_type (`direct`/`staffing_agency`), rating (1–5), notes | unique `[user_id, normalized_name]`; matched also by `[user_id, domain]` |
| **Application** | user_id, company_id, title, source_url, normalized_url, linkedin_url, official_url, description (Markdown), status, location_type (`remote/hybrid/onsite`), employment_type (`full_time/contract/contract_to_hire`), source (`linkedin/company_site/referral/job_board/other`), applied_at, salary_min, salary_max, salary_currency, salary_period, asked_referral (bool), reached_out (bool), notes (Markdown), extraction_status (`pending/processing/done/needs_review/failed`), extraction_error, user_edited_fields (jsonb), last_activity_at, searchable (tsvector) | unique `[user_id, normalized_url]` when URL present; indexes on `[user_id, status]`, `[user_id, applied_at]`, `[user_id, last_activity_at]`, GIN on searchable |
| **StatusChange** | application_id, from_status, to_status, changed_at | immutable history; powers analytics |
| **InterviewRound** | application_id, name, position, scheduled_at, interview_type (`phone_screen/technical/behavioral/culture_fit/system_design/hiring_manager/other`), outcome (`pending/passed/failed`), notes (Markdown) | |
| **Contact** | user_id, company_id (optional), name, linkedin_url, email, role (`hr/recruiter/referrer/interviewer/other`), notes | |
| **ApplicationContact** | application_id, contact_id, role (`hr/referrer`) | join; unique `[application_id, contact_id, role]` |
| **InterviewRoundContact** | interview_round_id, contact_id | join (interviewers) |
| **LlmUsage** | user_id, application_id, model, input_tokens, output_tokens, success (bool), error, created_at | daily quota = count today (in the user's time zone) |
| **Export** | user_id, format (`csv/pdf/full`), filters (jsonb), status, file (Active Storage) | for async exports |

**Statuses:** `wishlist, applied, screening, interviewing, offer, accepted, rejected, withdrawn, ghosted` (Rails enum backed by a string column, easy to extend).

**Analytics definitions**
- Count by status: current status counts within the filter (on the dashboard: a date range, all time by default).
- **Interview success rate** = among applications with ≥ 1 interview round, the share that ever reached `offer` or `accepted`.
- Total offers = applications that ever reached `offer` or `accepted` (from StatusChange).
- Response metrics (v1.1-ready): time from `applied` to the first next status, from StatusChange.

---

## 5. Architecture

- **Monolith:** Rails 8.1 serving server-rendered HTML with Turbo (Drive/Frames/Streams). Stimulus only where needed (Kanban drag, theme toggle, auto-submit filters, clipboard/paste).
- **Business logic:** skinny controllers. Logic lives in models, concerns (`Searchable`, `TracksStatusHistory`, `UserOwned`) and service objects using the command pattern (`.call`):
  - `Applications::CreateFromUrl`
  - `JobExtraction::Run`
  - `JobExtraction::Adapters::{Greenhouse,Ashby,Lever,JsonLd,Generic}`
  - `JobExtraction::LlmExtractor`
  - `Companies::FindOrCreate`
  - `Search::Applications` (adapter interface; the PostgreSQL implementation now, Elasticsearch later)
  - `Exports::Csv`, `Exports::Pdf`, `Exports::FullData`
  - `Analytics::Dashboard`
  - `Accounts::Destroy`
- **HTTP fetching:** `SafeFetcher` resolves DNS, blocks private/loopback/link-local/metadata IPs (incl. `169.254.169.254`), allows only http/https, re-validates on redirects (max 3), 10s timeout, 2 MB body cap, and sends a generic User-Agent.
- **Real-time:** Turbo Streams over Solid Cable for extraction status. No polling.
- **i18n:** every string goes through `t(...)`; `config/locales/{en,vi}`; locale comes from the user setting (default: browser `Accept-Language`).

### 5.1 Background jobs (Solid Queue)

| Job | Trigger | Retry | Idempotency | Failure behavior |
|---|---|---|---|---|
| `JobExtractionJob` | Application created from URL / "Retry" | 3× with exponential backoff on network/5xx/429; no retry on 4xx or invalid key | Skips if already `done`; never overwrites user-edited fields | `failed` + reason shown; app stays usable |
| `ExportJob` | Every CSV/PDF export and the full data export | 2× | Keyed by Export record | Export marked failed; user notified in UI |
| `AccountDestroyJob` | Delete account | 3× | Safe to re-run | Logged |

### 5.2 LLM (Claude)

- **Key:** per user, stored with Active Record Encryption, never logged (filter_parameters), shown masked. It is validated with a cheap call when saved.
- **Model:** `claude-haiku-5-5`, structured output (JSON Schema). Input is truncated to a safe token budget.
- **Output language:** always English, whatever the user's UI locale. No translation of JD content.
- **Inputs:** fetched page content, or JD text pasted manually by the user (same extractor).
- **Quota:** `LlmUsage` count for today ≥ `llm_daily_limit` means the LLM is skipped. The job falls back to ATS/JSON-LD only. If title, company or description is still missing, the application becomes `needs_review` with "Daily limit reached". Requests that failed at no cost don't count.
- **No key:** same fallback. Greenhouse, Ashby and Lever still work.
- **Errors:** invalid key leads to `failed` and a prompt to fix it in Settings. 429/5xx lead to retries. None of this holds up a job whose title, company and description are already known.
- **Prompt-injection safety:** page content is treated as data. The LLM output is validated against a schema and enums before saving.

---

## 6. Non-functional requirements

- **Performance:** < 2 s for basic operations; no N+1 (use `strict_loading` in dev/test + Bullet); indexes as in §4; bulk inserts where possible; fragment caching on dashboard cards.
- **Security:** see **§6.1** (input validation, SQL/XSS/prompt injection, SSRF, CSV injection, access control, rate limiting).
- **Privacy:** the app stores third-party PII (recruiter names/LinkedIn). Account deletion hard-deletes all user data, and a full data export is available.
- **Accessibility:** semantic HTML, keyboard-operable Kanban fallback (a status dropdown on each card), sufficient contrast in both themes.
- **i18n:** EN + VI UI at launch. Job data (JD, titles, notes from parsing) is English only and is not translated.
- **Scale:** single node is fine for v1. Horizontal scaling stays possible because the app is stateless, with Solid Queue/Cache/Cable in PostgreSQL.

### 6.1 Input validation & injection defense (decided: mandatory for every milestone)

**Principle:** every input is untrusted. That covers form fields, pasted URLs, pasted JD text, fetched pages, ATS API responses and LLM output. Validate on the way in, store as plain data, and escape on the way out.

| Threat | Defense |
|---|---|
| **SQL injection** | Only Active Record / Arel with bound parameters. Never interpolate input into SQL strings (`where("x = #{...}")` is forbidden). `pg_search` queries use bound params. Sort/filter params are checked against allowlists (column names, enum values). Brakeman runs in CI. |
| **XSS / JavaScript injection** | ERB auto-escaping everywhere. `html_safe` / `raw` on user or fetched content is forbidden. Markdown (JD, notes) is rendered with raw HTML disabled and then passed through a strict Rails sanitizer allowlist. Strict **Content Security Policy** (no inline scripts, nonces for importmap). Link fields (`source_url`, `linkedin_url`, `website`…) only accept `http`/`https`, so `javascript:` and `data:` are rejected. External links open with `rel="noopener noreferrer nofollow"`. |
| **HTML from fetched pages** | Fetched HTML is never stored or rendered as HTML. It is converted to plain text (scripts, styles, iframes, comments and attributes stripped) before it reaches the LLM or the database. |
| **Prompt injection** (via fetched pages or pasted JD) | Prompt injection cannot be filtered out with 100% certainty, so the design makes it **harmless**: (1) the system prompt and the untrusted page text are kept strictly separate, and the page text is wrapped in delimiters and labeled as data only; (2) the LLM has **no tools with side effects**: it can only return one structured "job fields" object; (3) the output is validated against a schema: enums from allowlists, max lengths, URLs re-validated, numbers range-checked, and any HTML stripped; (4) invalid output → `needs_review`, never saved blindly; (5) known injection phrases ("ignore previous instructions"…) are flagged and the application is marked `needs_review`. The user's API key and other users' data never appear in the prompt. |
| **SSRF** | `SafeFetcher` (§5): http/https only, DNS resolved and private/loopback/link-local/metadata IPs blocked, redirects re-checked, timeout and size caps. |
| **CSV / formula injection** (exports) | Cells starting with `=`, `+`, `-`, `@`, tab or carriage return are prefixed with `'` before writing the CSV. |
| **Mass assignment** | Strong parameters with explicit `permit` lists. `user_id` is never accepted from params; it is always set from `Current.user`. |
| **Broken access control (IDOR)** | Every lookup goes through `Current.user.applications.find(...)` etc. Request specs assert that accessing another user's record returns 404. |
| **CSRF / sessions** | Rails CSRF protection on, secure + HttpOnly + SameSite cookies, session reset on sign-in. |
| **Abuse / brute force** | Rails 8 `rate_limit` on sign-in, sign-up, password reset, URL submission and paste-JD extraction. Input length limits (e.g. URL ≤ 2,048 chars, pasted JD ≤ 100 KB). |
| **Secrets** | API keys use AR Encryption, are masked in the UI and filtered from logs and errors (`filter_parameters`). |
| **Dependencies** | `bundler-audit`, `importmap audit` and Brakeman in CI; pinned versions (R9). |

**Testing:** security specs are part of the definition of done. They cover XSS payloads in every text field and Markdown, `javascript:` URLs, SQL-like search strings, CSV formula cells, SSRF targets (`127.0.0.1`, `169.254.169.254`, `localhost`, private ranges, redirect-to-private), cross-user access, and a prompt-injection fixture page whose output must still pass schema validation.

## 7. Observability (v1)

- Mission Control – Jobs at `/jobs` (restricted): with the deployment. Development runs its jobs inside the web server, without Solid Queue, so there is nothing for it to show.
- The `LlmUsage` table: per-user tokens and success/failure, shown in Settings.
- Rails structured logs, with extraction failures logged with the adapter and reason.
- Error tracking/APM (e.g. Sentry) is deferred until deployment.

## 8. Environments & delivery

- **Now:** local only (`bin/dev`, PostgreSQL 19 in Docker via `postgres:19-alpine`).
- **Later (separate plan):** Kamal 2. Recommended target is **AWS Lightsail (~$12/mo) + Cloudflare Free (DNS/SSL/Tunnel) + R2 for exports/backups**, with a path to EC2 + RDS. Cloudflare Containers was evaluated and not chosen (sleeping instances, no managed Postgres, Solid Queue needs an always-on worker, no Kamal support).
- **CI:** GitHub Actions running RuboCop, Brakeman, bundler-audit and RSpec (incl. system tests).
- **Workflow:** one PR per milestone (or smaller), using `pull_request_template.md` (Jira line removed).

### Milestones
1. **Foundation + Auth:** `rails new`, stack setup, layout/theme/i18n, email + Google sign-in, settings, CI.
2. **Core CRUD:** Companies, Contacts, Applications, Interview rounds, status history, filters (incl. the 30-day default and date basis).
3. **Paste URL + extraction:** SafeFetcher, ATS adapters, JSON-LD, Claude extractor, quota, Turbo Stream updates, duplicate detection.
4. **Kanban:** drag-and-drop with the Closed column and history writes.
5. **Search:** pg_search behind `Search::Applications`.
6. **Export + Dashboard:** CSV/PDF of the filtered list, analytics, upcoming interviews, full data export, account deletion.

## 9. Testing & definition of done

- RSpec for models, services, requests and jobs (happy and sad paths), following `rules.md` conventions.
- System tests (Capybara) for: sign up/in (email + Google mocked), paste URL → filled application, Kanban drag, filtering, export.
- External HTTP and LLM calls are recorded with VCR/WebMock. No live calls in tests.
- No coverage percentage target, but every service object has tests.
- Security specs from §6.1 for every input the milestone adds.
- A milestone is **done** when CI is green, both locales have no missing keys (`i18n-tasks`), no N+1 is reported, and the PR template is filled (performance checklist included).

---

## 10. Assumptions

| # | Assumption |
|---|---|
| A1 | Start over from a fresh `rails new`. Only `rules.md`, `requirements.md`, `pull_request_template.md` and `company_list.csv` (as reference only) are kept. |
| A2 | No CSV import of `company_list.csv` in v1. It was only used to choose which fields to store. |
| A3 | Duplicate URL (same user, normalized) → warn and open the existing application; nothing new is created. |
| A4 | New applications from a URL start in status `wishlist`; the user moves them to `applied` (which sets `applied_at` if empty). |
| A5 | A separate `extraction_status` is used, so it never mixes with the application status. |
| A6 | Extraction never overwrites fields the user has edited manually. |
| A7 | Google sign-in with an email matching an existing account links to that account. |
| A8 | Only the `user` role in v1; no admin UI. |
| A9 | Companies and Contacts are private per user. |
| A10 | JD and notes are Markdown (rendered safely), not Action Text. |
| A11 | Daily LLM quota resets at midnight in the user's time zone (default: browser time zone). |
| A12 | Deployment target is Kamal 2 → AWS Lightsail + Cloudflare in front. To be confirmed in a separate deploy plan. |
| A13 | **Decided:** `rules.md` will be updated from "Ruby 3.x syntax" to "Ruby >= 4.0.10 syntax". |
| A14 | Importmap (no Node build) is used; DaisyUI and Font Awesome are loaded via the Tailwind plugin/vendor files. |
| A15 | **Decided:** every export (CSV, PDF, full data) always runs as a background job. |
| A16 | The "Paste job description" box can be used on any application; with a key and quota, the pasted text is run through the LLM extractor. |
| A17 | **Decided:** parsed job data is stored in English only; JD is never translated. Only the UI is bilingual. |

## 11. Open risks / unknowns

| # | Risk | Mitigation |
|---|---|---|
| R1 | **LinkedIn** blocks server-side fetching, so data will often be incomplete. | **Decided:** v1 uses manual paste of the JD text (optionally LLM-extracted); a browser extension may come in v2. |
| R2 | ATS/job board HTML and APIs change without notice. | **Decided:** adapter pattern, recorded fixtures, LLM fallback, clear failure UI. |
| R3 | **LLM extraction accuracy** (wrong enums, hallucinated salary). | **Decided:** schema/enum validation, ATS data as hints, user review, never overwrite edits. |
| R4 | **Malicious input:** SSRF, prompt injection, SQL injection, XSS/JavaScript injection, CSV injection. | **Decided:** full defense set in §6.1, with security specs required for done. Residual risk: prompt injection can't be fully filtered; it is contained by having no side-effect tools plus schema validation. |
| R5 | Storing **users' API keys** is sensitive. | **Decided:** AR Encryption, masked display, filtered logs, deleted when the user removes the key or the account. |
| R6 | Some job sites block bots or need JavaScript rendering. | **Decided:** no headless browser in v1. The app detects these cases and shows a clear notice asking the user to paste the JD manually (see §3.2 step 7). |
| R7 | **Bilingual UI from v1** roughly doubles copy work; translations may lag. | **Decided:** scope limited to UI strings (job data stays English); `i18n-tasks` in CI fails on missing keys. |
| R8 | **Kanban in v1** is the most front-end-heavy part. | **Decided:** SortableJS + Stimulus, server-side state, a status dropdown as fallback. |
| R9 | DaisyUI 6 / Rails 8.2 may ship during development. | **Decided:** pin versions; upgrade deliberately in a dedicated PR. |
| R10 | Existing local DB ran PostgreSQL 17; data files are not compatible with 19. | **Decided and done:** local Docker upgraded to PostgreSQL 19 (new volume) and old data migrated. |
| R11 | Cloudflare + AWS cost estimates are approximate. | **Decided:** re-verify pricing in the deploy plan. |
