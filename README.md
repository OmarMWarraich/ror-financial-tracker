# Financial Tracker

A Rails and Hotwire app for exploring stock watchlists, portfolio calculations
and earnings research. The public examples use fictional data. The app does not
place real orders, move money or provide investment advice.

## Run with Docker Compose

Use Docker with Compose v2 and run these commands from the repository root.
Free port 3000 first if you are already running `bin/dev`.

**New checkout only:** If you have neither `.env.docker` nor existing data volumes,
run `ruby bin/compose-env` once. For an existing installation, reuse the original
file. It contains the database password and encryption keys. Keep it private and
back it up securely.

**Optional market dashboard:** For authorized local use, set
`MARKET_DASHBOARD_ENABLED=1` and supply `EQUIBLES_API_KEY` in `.env.docker`.
Only `web` receives these settings. Leave the flag at `0` for the fictional demos.

```sh
WEB_PORT=3000 docker compose --env-file .env.docker up --build -d --wait
```

Open **[Financial Tracker](http://127.0.0.1:3000/)**. The dashboard shows a
notice when market data is disabled. No provider keys are needed for the demos.

`--env-file` goes before `up`. The command builds the images, starts the whole
stack in the background and waits for health checks. Run it again after code
changes: Compose builds the source into the image.
On Windows, the image build also normalizes `bin` script line endings for
existing checkouts; Git keeps `bin` scripts in Unix format for fresh checkouts.

## Try the app

| Page                                                           | What to try                                                                                                                       |
| -------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| [Portfolio examples](http://127.0.0.1:3000/portfolio_examples) | Compare allocations, cost basis and gains. Switch to missing prices to see how incomplete totals are handled.                     |
| [Research policy lab](http://127.0.0.1:3000/research_demo)     | Compare accepted and rejected fictional observations and inspect the reasons.                                                     |
| [Watchlist](http://127.0.0.1:3000/my_portfolio)                | Sign in to manage tracked symbols. Private quotes require separate approval.                                                      |
| [Strategy sandbox](http://127.0.0.1:3000/sandbox_accounts)     | Sign in to test spending limits and inspect simulated fills. Sandbox accounts retain an audit history and block account deletion. |

The dashboard switch does not enable private provider connections or paid AI
requests. Research chat is separate and off by default.

## Data attribution

**[Data by Equibles](https://equibles.com/)**. When enabled, these features use
the [Equibles REST API](https://equibles.com/docs/api):

- **Market dashboard:** US stock listings, company names and sectors, stock
  quotes, daily price and volume history, and quarterly diluted earnings per
  share (EPS).
- **Equibles Evidence:** a private quote for a single stock, fetched only when
  the account owner requests a refresh.
- **Earnings research:** earnings call details, transcripts with speaker labels
  and earnings briefs. Research chat can also retrieve these through the
  [Equibles MCP server](https://equibles.com/mcp).

The fictional demos do not use Equibles data. See the
[Equibles licensing guide](https://equibles.com/docs/licensing) for display and
attribution requirements.

## What runs

[Compose](compose.yml) starts six long-running services. Only `web` publishes a
host port, on `127.0.0.1`. No host PostgreSQL or Redis service is needed.

| Service                                                     | Role                                                                                    |
| ----------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `web`                                                       | Serves the Rails app and [health endpoint](http://127.0.0.1:3000/up).                   |
| `postgres`                                                  | Stores application data and research vectors.                                           |
| `redis`                                                     | Handles job queues, live updates and dashboard preferences.                             |
| [worker](config/sidekiq.yml)                                | Five Sidekiq threads handle cleanup (`maintenance`) and ingestion (`default`).          |
| [research_worker](config/sidekiq_research.yml)              | Two Sidekiq threads run research conversations on `research`.                           |
| [scheduler](app/services/evidence_maintenance_scheduler.rb) | Recovers stalled runs and queues quote expiry and research disposal every five minutes. |

`prepare` runs `db:prepare` once and **should exit with code 0**. The `test`
service runs only on request. The two Sidekiq processes provide seven job
threads in total. [bin/dev](bin/dev) starts only Rails and the CSS watcher via
[Procfile.dev](Procfile.dev), with no workers, scheduler, PostgreSQL or Redis.

## Common commands

| Task                                          | Command                                                                                              |
| --------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Check services, including `prepare`           | `docker compose --env-file .env.docker ps --all`                                                     |
| Inspect startup issues                        | `docker compose --env-file .env.docker logs --tail 100 prepare web worker research_worker scheduler` |
| Run Rails tests in the separate test database | `docker compose --env-file .env.docker --profile test run --rm test`                                 |
| Stop without deleting data                    | `docker compose --env-file .env.docker stop`                                                         |

Avoid `down -v`: it deletes the named volumes, including the database.

## Documentation

- [Development, testing and database operations](docs/development.md)
- [Feature walkthroughs, market data and provider permissions](docs/features.md)
- [Research architecture, evaluation and limitations](docs/research.md)
- [Hotwire Native clients and device test status](native/README.md)
- [Superseded roadmap](docs/history/advisory-roadmap.md)
