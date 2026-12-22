# Development and operations

[Quick start](../README.md#run-with-docker-compose) | [Host setup](#local-setup-without-containers) | [Frontend](#frontend-and-ui-development) | [Tests](#tests) | [Database upgrades](#postgresql-vector-foundation) | [Production](#docker-and-production)

Use Compose for the full local stack. Run commands from the repository root.
Test counts below are dated checkpoints, not a current release guarantee.

## Stack

- Ruby **3.3.0**, Rails **7.1.3.4**, and Bundler **2.5.6**, as recorded in the lockfile.
- PostgreSQL with pgvector and Active Record, plus Redis and Sidekiq.
- Puma, Devise, Turbo, Stimulus, and importmap-rails.
- Tailwind CSS, shadcn-ui and Sprockets, with Bootstrap and SassC compatibility.
- Minitest, with Capybara/Selenium configured for Chrome system tests.

See [Gemfile](../Gemfile) and [Gemfile.lock](../Gemfile.lock) for dependencies.

## Local Docker Compose (Recommended)

Follow the [quick start](../README.md#run-with-docker-compose) for setup and
rebuilds. [Compose](../compose.yml) uses digest-pinned PostgreSQL 16.15 and
Redis 7.4.12 images. Neither publishes a host port or imports host data. To use
a different web port, change the inline `WEB_PORT=3000` in the startup command.
For optional provider access, see [dashboard configuration](features.md#c01-real-data-stocks-and-earnings-dashboard).

`prepare` waits for PostgreSQL and must finish successfully before the app
starts. Health checks cover PostgreSQL readiness, Redis PING, Rails `/up`,
each Sidekiq process and the scheduler. Compose
explicitly opts into development HTTP for exact loopback/emulator hosts because
Docker forwards desktop requests from its bridge address. This opt-in never
applies in production, does not trust forwarded headers, and does not permit
arbitrary LAN hosts. The web port must stay bound to loopback; devices/LAN need
reviewed HTTPS rather than expanding that exception.

[bin/compose-env](../bin/compose-env) exclusively creates an ignored mode-0600
`.env.docker` with independently generated database/session/encryption secrets.
It refuses to overwrite an existing file. **Keep and securely back up those
original secrets with the named volumes**: changing the database password does
not reset an initialized database, and losing encryption secrets makes encrypted
records unreadable. Never print interpolated `docker compose config` output;
use `config --quiet`. Secrets, local plans, host credentials and stored uploads
are excluded from the build context.

See [common commands](../README.md#common-commands) for status, logs and stopping
the stack. To remove containers and the network while keeping named volumes,
use `docker compose --env-file .env.docker down`.

Do not use `down -v` or delete `.env.docker` as a routine reset. PostgreSQL's named
volume mounts its verified `/var/lib/postgresql/data`; Redis persists AOF under
`/data`; application uploads use a separate storage volume.

### Workers and scheduling

- [worker](../config/sidekiq.yml) has five threads. It checks `maintenance`
  before `default`, where [ingestion](../app/jobs/research_ingestion_job.rb) runs.
- [research_worker](../config/sidekiq_research.yml) has two threads and consumes
  only `research` for [agent runs](../app/jobs/research_agent_job.rb).
- The [scheduler](../app/services/evidence_maintenance_scheduler.rb) checks for
  stalled runs at startup and every five minutes. It enqueues quote expiry and
  [research disposal](../app/jobs/research_disposal_job.rb) on `maintenance`.
  Its heartbeat records both successful enqueues, not job completion.

Sidekiq uses `REDIS_URL`. Redis also supports live updates and dashboard
preferences. `noeviction` and AOF with `appendfsync everysec` do not make Redis
a backup. Jobs can run more than once, and a failure can lose recent writes.
There is no trading, scheduled broker refresh or Sidekiq Web UI.

The safe follow-on [ExpireEquiblesEvidenceJob](../app/jobs/expire_equibles_evidence_job.rb)
reuses the existing retention policy under row locks and rechecks current rights
and original deadlines. It is idempotent, has no arguments or provider requests,
and does not decrypt credentials. In addition to scheduled cleanup, enqueue it explicitly when needed:

```sh
docker compose --env-file .env.docker exec -T web \
  bundle exec ruby bin/rails runner 'ExpireEquiblesEvidenceJob.perform_later'
```

Scheduling is best effort, **not a wall-clock deletion guarantee**. Access and
explicit refresh still enforce retention independently. A real argument-free
job was queued while the worker was stopped; its synthetic database row and
Redis queue survived database/queue container recreation, and the restarted
worker purged the evidence. Synthetic records and the smoke-test marker were
removed afterward. No actual provider account or credential was exercised.

Validated locally: health checks, HTTP demo/auth boundaries, isolated test DB,
volume persistence through PostgreSQL/Redis container recreation, worker restart,
eager loading, and the final production image build. Public image pulls required
a session-only credential-free Docker configuration because the local credential
helper stalled; existing Docker settings were not changed.

### PostgreSQL vector foundation

The database image builds pgvector **0.8.1** from a SHA-256-checked release archive
on the **same PostgreSQL 16.15 base digest** in [Dockerfile.postgres](../Dockerfile.postgres).
Only the extension library and SQL/control files enter the final image.
Portable compilation disables architecture-specific optimization flags.
This does not initialize a new cluster, change database users/passwords or move
data: the existing `postgres_data` volume and `/var/lib/postgresql/data` stay put.
Installing the image makes `vector` available; it does not itself enable the
extension in any database. Database migrations must enable it separately.

Before upgrading an existing local installation:

```sh
docker compose --env-file .env.docker build postgres
ruby bin/pgvector-rehearsal
# Only after the rehearsal passes:
docker compose --env-file .env.docker up -d --no-deps --wait postgres
docker compose --env-file .env.docker build web
docker compose --env-file .env.docker run --rm --no-deps prepare
docker compose --env-file .env.docker up -d --wait
```

[bin/pgvector-rehearsal](../bin/pgvector-rehearsal) backs up the running development
database, restores into a uniquely named, network-isolated temporary container
using memory-backed scratch storage, and checks every public table's row count
and content fingerprint, indexes and non-internal triggers. It also checks
pgvector's exact cosine join, ordinary SQL rollback and the ledger trigger's
actual rejection behavior. A second private dump/restore proves populated
1,536-dimensional vectors survive alongside the original public tables.
It never writes to the source database. Concurrent
source changes cause explicit failure; rerun during a quiet window. The helper
container is removed on success/failure, but the backup is intentionally kept.

Backups are mode 0600 under ignored `storage/backups/`; their parent is mode
0700 and the build context excludes them. They contain private application data:
do not commit, publish or attach them. Securely retain the original `.env.docker`
and encryption secrets separately; the database dump alone is not a full disaster
recovery backup of roles, secrets, Redis, uploads or an entire PostgreSQL cluster.
This local small-database rehearsal is not a production backup schedule,
encrypted offsite storage, point-in-time recovery or a measured restore SLA.

Verified 2026-11-07: the existing development database restored successfully before
the image change; PostgreSQL 16.15, the original named volume and the cluster's
system identifier survived recreation. The existing app health endpoint passed.
The installed extension files report version 0.8.1.

Rollback is conservative: stop new research writes and roll back application
code first, retaining the pgvector-capable database image, extension, research
tables and vectors. Do **not** disable/drop `vector`, cascade-drop its dependent
objects, reset the volume, or return an extension-using cluster to a base image
without its library. If an engine/image change must be reversed, test a restore
into a separate compatible image/volume before switching connections; retain the
original volume and backup. A return to a pre-vector backup is explicitly a
data-loss recovery decision for all writes since that backup, not routine rollback.

For host/managed PostgreSQL, install the same extension version through the
provider or PostgreSQL administrator, verify it in an isolated restore and keep
the existing database/roles. Extension installation/creation privileges are
environment-specific; local Compose's `rails` role is a superuser, which is not
a production least-privilege recommendation. Production availability, privileges,
backup/restore and target-platform compatibility remain deployment gates.

## Local Setup (Without Containers)

For web and CSS development only, run these commands from the repository root.
Start host PostgreSQL first: the default connection uses a local socket, not the
Compose database. [bin/dev](../bin/dev) does not start PostgreSQL, Redis,
Sidekiq or the scheduler. Use Compose for queued work and scheduled cleanup.

### Prerequisites

Install Ruby 3.3.0, PostgreSQL 16 with pgvector 0.8.1 available, a JavaScript runtime such as Node.js for ExecJS/asset compilation, and native build tools for gems such as `pg` and `sassc`. PostgreSQL development headers and `pg_config` must be available when compiling `pg`.
Schema persistence uses SQL to retain append-only sandbox triggers; use PostgreSQL
client tools compatible with your server. Containers install verified PostgreSQL
16 client packages from the official signed PGDG repository. The canonical
[db/structure.sql](../db/structure.sql) is generated against the container's PostgreSQL
16 server; do not replace it with a Ruby schema that drops triggers.

The default database configuration connects over a local socket using your operating-system username. That PostgreSQL role must exist and have permission to create databases. Adjust [config/database.yml](../config/database.yml) if your local setup uses a different role, password, or host.

### Install Dependencies

```sh
gem install bundler -v 2.5.6
bundle install
npm ci
```

The committed lockfile includes Linux and Apple Silicon macOS platforms. If Bundler rejects another platform, add it before installing:

```sh
bundle lock --add-platform "$(ruby -e 'puts Gem::Platform.local')"
bundle install
```

This updates the lockfile; review that change before committing it.

### Credentials

Obtain the existing Rails master key from the project maintainer and place it in `config/master.key`, or supply it through `RAILS_MASTER_KEY`, to decrypt the committed [config/credentials.yml.enc](../config/credentials.yml.enc). Never commit the key or API tokens.

### Prepare the Database and Start Rails

```sh
ruby bin/rails db:prepare
bin/dev
```

Open <http://localhost:3000> and register an account. The default database names are `myapp_development` and `myapp_test`. [db/seeds.rb](../db/seeds.rb) currently contains no sample records or preconfigured accounts.

For Rails alone, use `ruby bin/rails server`. [bin/setup](../bin/setup) is an
environment refresh, not a replacement for the frontend dependency install.

## Frontend and UI development

The desktop-first shared shell uses Avi Flombaum's
[shadcn/ui on Rails](https://github.com/aviflombaum/shadcn-rails), pinned to
`shadcn-ui` 0.0.15, with Tailwind CSS 3.4.19 (`tailwindcss-rails` 3.3.x).
Rails ERB, Sprockets, import maps, Turbo and Stimulus remain the frontend
architecture throughout, including Dashboard. The user corrected the earlier
React request: charts and UI-preference state use Rails ERB and Stimulus only.
React, React DOM, esbuild and the separate JavaScript build task are removed.

After [host setup](#local-setup-without-containers), build CSS once with:

```sh
bundle exec ruby bin/rails tailwindcss:build
```

For live rebuilds, `bin/dev` uses Foreman to run Rails and the Tailwind watcher.

Node packages supply Tailwind's theme plugins only. The typography plugin's
selector parser is overridden to patched 6.1.5; keep this override until the
plugin removes its vulnerable exact dependency. Do not upgrade Tailwind to v4
without migrating the upstream v3 configuration and checking compatibility.
Docker development and production builds install the locked CSS dependencies
and compile Tailwind. After source changes, rebuild the Compose image; Compose
does not bind-mount this checkout or run a CSS watcher.
Only compiled Tailwind output is linked by Sprockets. SassC still compiles
the legacy Sass grid, but CSS compression is disabled because Tailwind already
minifies its modern CSS and SassC's compressor cannot parse that color syntax.

Components generated from the MIT-licensed gem are application-owned in
`app/helpers/components` and `app/views/components/ui`. The button, badge,
card and alert copies preserve HTML/data/accessibility attributes; cards are
fluid rather than the upstream fixed-width demo. Use `render_button`,
`render_card`, `render_badge` and `render_alert` for new shared patterns.
**Generators overwrite component customizations:** inspect a generator in an
isolated checkout before adding another component; never rerun one blindly.

This is an incremental Bootstrap migration. Only Bootstrap's Sass **grid**
remains; its component CSS, reboot and JavaScript are no longer loaded.
`app/assets/stylesheets/ui.css` provides a temporary Tailwind-backed vocabulary
adapter for legacy ERB classes (`btn`, `card`, `form-control`, `table`, alerts
and display utilities), plus shared form defaults. Convert remaining legacy
markup as each page is revised instead of copying long class strings.

The shell has desktop collapse, grouped navigation, a mobile focus-trapped
drawer with Escape/overlay dismissal, a native HTML profile disclosure,
keyboard focus styles and reduced-motion support. No unsupported global search
or notification inbox is shown. Existing page-specific search, private-data
gates, form names, Turbo IDs and user workflows remain intact.
Wrapped search/list fragments replace their Turbo targets rather than appending
duplicate frame IDs. Stock-search redirects target the full page so unavailable
evidence errors remain visible outside the search frame.
Flash toasts slide/fade in, remain visible for 3 seconds, then fade out over
200 ms and are removed. Manual dismissal uses the same exit animation.
Reduced-motion preferences minimize animations; Turbo caching removes stale
toasts so they do not reappear when navigating back. Inline page warnings stay
visible.

The top bar offers Light (default), Grey (charcoal), Dark, Ground and Green
themes. Ground uses soil-brown surfaces, warm sand text and clay accents; Green
uses deep forest surfaces, pale sage text and fern accents. Both include
high-contrast status colors. Selection is local to this browser, persisted in
`localStorage`, and synchronized across
tabs and Turbo navigation. `app/javascript/theme.js` is a small, blocking
Sprockets asset before stylesheets so a saved theme applies before first paint;
it does not introduce another JavaScript pipeline. Without JavaScript the
selector stays hidden and Light remains usable. Storage failures are reported
and theme changes still work for the current page. Use semantic shadcn colour
tokens for new surfaces; avoid fixed light backgrounds in page-specific CSS.

UI validation:

```sh
npm run test:ui
bundle exec ruby test/helpers/ui_components_test.rb
bundle exec ruby bin/rails test test/integration/application_shell_test.rb
SECRET_KEY_BASE_DUMMY=1 bundle exec ruby bin/rails assets:precompile
```

### Stock picker flow

```mermaid
sequenceDiagram
    actor User
    participant Picker as StockPicker Controller
    participant Form as Rails Form
    participant Route as dashboard_listings_path
    participant Panel as Suggestions Panel

    User->>Form: Focus stock input
    Form->>Picker: open
    Picker->>Panel: Display listbox panel

    User->>Form: Type symbol or company
    Form->>Picker: schedule
    Picker->>Route: Search current query
    Route-->>Picker: Listing results
    Picker->>Panel: Render options
    Picker->>Form: Update ARIA expanded state

    User->>Form: Navigate with keyboard
    Form->>Picker: key
    Picker->>Panel: Highlight selected option

    opt More results available
        User->>Panel: Select Load more listings
        Panel->>Picker: more
        Picker->>Route: Request next page
        Route-->>Picker: Additional listings
        Picker->>Panel: Append options
    end

    alt Submit search
        User->>Form: Submit
        Form->>Picker: search
        Picker->>Route: GET selected query
        Route-->>User: Dashboard or listing response
    else Click outside
        User->>Form: Click outside or leave focus
        Form->>Picker: outside / blur
        Picker->>Panel: Hide panel
    end
```

## Tests

The Compose test profile uses `financial_tracker_test`, the test Active Job
adapter and fake providers. It mounts only the nonsecret [.env.example](../.env.example)
read-only for the environment generator tests. The actual environment files
stay outside the image. Run the second command with `web` running.

```sh
docker compose --env-file .env.docker --profile test run --rm test
docker compose --env-file .env.docker exec -T web bundle exec ruby bin/rails zeitwerk:check
```

### Historical checkpoints (2026-11-05)

The container suite passed 207 tests and 2,742 assertions with two test workers.
The production image also built and booted with an ephemeral smoke secret.
Secret-generation tests verify mode 0600, independent values, no secret output,
and refusal to overwrite existing secrets. Retention tests cover current rights,
original retention deadlines, preserved fresh evidence, idempotency, and no
provider requests. The expanded suite also covers owner isolation, password
approval, synthetic ledger concurrency/idempotency/expiry, SQL append-only
protections, explicit account-closure refusal, structured-research rejection,
disabled deposit contracts and native navigation metadata. Container
recreation/restart verification is described above.

A-E baseline, before the container/maintenance additions, verified on 2026-11-05
with Ruby 3.3.0, Rails 7.1.3.4 and Minitest 5.27:

```sh
RAILS_ENV=test bundle exec ruby bin/rails test --seed 12345
# 151 tests, 2,220 assertions; zero failures, errors or skips.
RAILS_ENV=test bundle exec ruby bin/rails zeitwerk:check
RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bundle exec ruby bin/rails assets:precompile
```

Eager loading and production asset compilation passed. The [walkthroughs](features.md#original-fixture-walkthrough-captures)
used fictional fixtures, not real accounts. See [native build and simulator evidence](../native/README.md).

### Host tests

With PostgreSQL running and a separate test database configured:

```sh
RAILS_ENV=test ruby bin/rails db:prepare
ruby bin/rails test
ruby bin/rails test test/models/stock_test.rb test/controllers/user_stocks_controller_test.rb
ruby bin/rails test:system
```

The Equibles client tests can run without PostgreSQL or a live API key:

```sh
bundle exec ruby test/services/equibles_client_test.rb
```

The standalone project-knowledge tests also need no database or network:

```sh
bundle exec ruby test/lib/project_knowledge_test.rb
```

The proof-of-concept checks exercise exact analytics and real Rails requests
without fixtures, data writes, external APIs, or the Rails test-case runner:

```sh
bundle exec ruby -Itest -e 'ARGV.each { |file| require_relative file }' \
  ./test/services/portfolio_analytics_test.rb ./test/integration/portfolio_demo_test.rb
```

Provider responses are stubbed; these checks do not validate a live subscription.
The model/controller regressions now cover real watchlist eligibility, duplicate
and 10-stock enforcement, owner-only removal, friend views, and authentication
rather than generated placeholder assertions. Dedicated private-connection
checks cover encrypted storage, redaction, cross-user denial, CSRF, password
step-up/lockout, stale evidence, expiry/revocation, nonce concurrency, and
disconnect/in-flight-read coordination.

**Resolved Rails runner incompatibility:** Ruby 3.3.0 / Rails 7.1.3.4 with
Minitest 6.0.6 reproduced `line_filtering.rb:7: wrong number of arguments
(given 3, expected 1..2)`. The test dependency is now constrained to compatible
Minitest 5.27 without upgrading Rails, Devise, or assets. Sidekiq 8.0.10 uses
connection_pool 2.5 because v3 fails to parse on Ruby 3.3.0; JSON stays below v3
because Rails 7.1 still passes its removed `create_additions` option. Both Linux
platforms are locked and image bundles are frozen, avoiding runtime lockfile
rewrites by the non-root user.
After `bundle install`, the affected regression selectors pass:

```sh
bundle exec ruby bin/rails test test/models test/controllers --seed 12345
bundle exec ruby test/services/kraken_read_only_client_test.rb
bundle exec ruby test/integration/broker_connections_test.rb
```

PostgreSQL and the migrated isolated test database are required for application
tests; no real API keys are needed. Tests generate/configure fake encryption
material only inside the test process. Passing these tests is not a native-device
test or authorization for a credentialed provider/account exercise.

System tests are configured to use Chrome through Selenium, so browser-based tests require Chrome and an available compatible driver. See [test/test_helper.rb](../test/test_helper.rb) and [test/application_system_test_case.rb](../test/application_system_test_case.rb).

## Project Knowledge Retrieval

Search established provider facts and current product decisions locally:

```sh
ruby bin/project-knowledge "Elvis AI"
ruby bin/project-knowledge "Kraken connection modes"
```

This dependency-free developer tool returns at most five ranked records with
sources, dates, and explicit fact/decision/open-question/implementation status.
The curated store is [config/project_knowledge.json](../config/project_knowledge.json);
update existing records when decisions change. It contains no credentials,
private account data, or raw conversation history. It is lexical retrieval, not
GraphRAG or an application-facing financial research service.

### Keeping Copilot's project context current

The [repository instructions](../.github/copilot-instructions.md) tell Copilot to
assess available context before each response, reuse relevant session evidence,
and retrieve only missing, uncertain, or stale facts before substantial work.
Do not repeat retrieval or other tool calls without a concrete evidence gap.
Update affected records after meaningful decisions or implementations.
Preserve record IDs, cite sources, date
updates, distinguish plans from working features, and run the knowledge tests
plus a representative query before completing a knowledge-store change.
This is curated maintenance by the working agent/developer, not automatic chat
ingestion or a background synchronization service.

A new or resumed session cannot assume its memory matches the repository.
Compare the task-relevant decisions, implementation status, sources, and
freshness already available; when their applicability is unknown, retrieve the
relevant records once and verify only unresolved details against cited sources.
This establishes sufficient context for the task, not whole-store parity or an
automatic freshness guarantee. Reconcile conflicting memory with current code
and explicit user decisions rather than silently carrying stale assumptions.

Before every authorized commit, review the staged changes against the store and
include affected knowledge updates in that same commit. If no reusable facts
change, leave records/dates untouched and note that the retrieval review required
no update. This is a review requirement, not a demand for artificial record churn
or permission to create commits.

Local Copilot agents with terminal access can run the same command; without a
terminal, they can read the JSON records directly. GitHub-hosted agents need the
instructions, JSON store, CLI, and library available in their committed/pushed
checkout. The ignored `plan.md` and `todo.md` remain local and must not be
force-added; reusable non-sensitive facts belong in the shared store.

Retrieval itself performs no network or model calls. Copilot still uses inference
for reasoning, coding, and tool orchestration, and retrieved text consumes context.
Instructions do not guarantee retrieval in every Copilot mode or inline completion.
The aim is less repeated reading/research, not guaranteed token or billing savings.

Equibles calls its built-in AI analyst **ALVIS** (sometimes transcribed as Elvis
or Alvish). See the [official ALVIS documentation](https://equibles.com/docs/alvis).
The browser feature is verified; a supported ALVIS inference API is not yet
verified. Do not confuse Equibles REST/MCP data access with an ALVIS chat API.

The [project overview](../README.md) describes the current application. The
[archived advisory roadmap](history/advisory-roadmap.md) is not a list of
implemented features.

## Docker and Production

[Dockerfile](../Dockerfile) builds a production image with precompiled assets and a non-root runtime user:

```sh
docker build -t financial-tracker .
docker run --rm -p 3000:3000 \
	-e RAILS_MASTER_KEY \
	-e SECRET_KEY_BASE \
	-e DATABASE_URL \
	-e REDIS_URL \
	-e ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY \
	-e ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY \
	-e ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT \
	financial-tracker
```

Export the listed secrets in your shell before running the container; never put
their values in the command, image or repository. Provider features remain
disabled until their owner-specific approval configuration is supplied.
The image explicitly invokes Ruby/Bash; no binstub chmod is needed. Use a PostgreSQL URL reachable
**from the container**; `localhost` inside the container is not your host machine.
The image does not include PostgreSQL/Redis; the entrypoint runs `db:prepare`.
The web image alone does not process jobs. Both [Sidekiq workers and the
scheduler](#workers-and-scheduling) need separate processes with matching
database, Redis and encryption configuration. The Compose file is for local
development, not a production deployment specification.

Production forces HTTPS. Deploy behind an appropriately configured TLS-terminating
reverse proxy; the plain HTTP mapping is not a complete production deployment.
Configure production mail delivery before relying on password recovery.

Relevant runtime settings:

| Setting                                        | Purpose                                                                                              |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| `RAILS_MASTER_KEY`                             | Decrypts Rails credentials when the key file is unavailable.                                         |
| `DATABASE_URL`                                 | Supplies a PostgreSQL connection URL, overriding matching database configuration values.             |
| `SECRET_KEY_BASE`                              | Runtime session signing secret when not supplied through Rails credentials.                          |
| `REDIS_URL`                                    | Dedicated Sidekiq Redis URL; defaults to loopback DB 0 outside Compose.                              |
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`         | Encrypts provider credentials and Kraken payloads, not Equibles JSONB snapshots.                     |
| `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`   | Independent Rails encryption configuration secret.                                                   |
| `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Independent Rails encryption key-derivation salt.                                                    |
| `MYAPP_DATABASE_PASSWORD`                      | Password for the default production `myapp` database role when not overridden by the connection URL. |
| `RAILS_MAX_THREADS`                            | Database pool size and Puma thread configuration; defaults to 5.                                     |
| `RAILS_LOG_LEVEL`                              | Production log level; defaults to `info`.                                                            |

See [config/environments/production.rb](../config/environments/production.rb), [config/database.yml](../config/database.yml), and [bin/docker-entrypoint](../bin/docker-entrypoint) for deployment behavior. The build's `SECRET_KEY_BASE_DUMMY` is only for asset precompilation, not a substitute for runtime credentials.
