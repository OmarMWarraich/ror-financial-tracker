# Application features and provider access

[Quick start](../README.md) | [Portfolio](#portfolio-proof-of-concept) | [Sandbox](#private-synthetic-strategy-sandbox) | [Dashboard](#c01-real-data-stocks-and-earnings-dashboard) | [Equibles terms](#c01-c03-verification-review-2026-11-07) | [Kraken](#private-connections-and-read-only-kraken-monitoring)

Start with the fictional examples. The local dashboard, private evidence and
read-only monitoring have different access requirements. A working API key does
not grant permission to share data, retain it or send it to a model.

## Equibles product scope

On 2026-12-23 the project owner confirmed receipt of all required written
approvals from Equibles Support. This is the date of confirmation, not the
provider's grant date. It supersedes earlier pending-consent notes in C03 and
[M0-03](research.md#provider-selection-and-unresolved-gates-m0-02-m0-03).

Evaluate a hosted, multi-user market data, portfolio analytics and research
product on web and mobile, not just the local showcase. Include historical
analysis, retained evidence, source-linked answers and sharing in the review.
These are review targets, not claims of delivery. The production dashboard
data source is still disabled. Written approvals do not configure individual
accounts, establish endpoint availability or authorize paid AI or trading.

## Application features

- Account registration, sign-in, and password recovery through Devise.
- Stock search from the owner's approved private Equibles evidence; shared watchlists retain identifier metadata, not a licensed customer feed.
- Personal portfolios with add/remove controls and a 10-stock limit in the tracking eligibility checks.
- User search by first name, last name, or email, with friend add/remove controls.
- Viewing other users' tracked stocks and adding them to your own portfolio.
- Turbo-driven search results, portfolio updates, and flash messages.
- Owner-only synthetic USD sandbox with bounded versioned mandates, deterministic
  fictional fills, idempotency, transactional limits and append-only audit.
- Public synthetic research-policy lab demonstrating rejection of untrusted instructions.
- Separately gated deposit-information review; no actionable funding destination or transport.

[Equibles](https://equibles.com/): stock market data API.

> **Quote timing:** A paid Equibles plan and verified rights are required. Provider plan claims do not establish the current user's entitlement or the age of a particular observation. Private evidence retains its actual timing/delay fields and refreshes only explicitly; shared watchlists are not a quote feed.

> **Data licensing:** API access alone does not authorize display to others. Active Pro conditionally covers attributed prices at least 15 minutes old, including historical daily prices. Free/Plus require prior written consent for end-user price display. See the [C03 review](#c01-c03-verification-review-2026-11-07) before enabling any hosted feed.

## Usage

- **My Portfolio** (`/my_portfolio`): search approved owner evidence and manage tracked identifiers; a watchlist is not a holdings ledger.
- **Equibles Evidence** (`/equibles_evidence`): private, explicitly refreshed quote evidence; disabled until rights and encryption are configured.
- **Private Connections** (`/broker_connections`): separately gated owner-only Kraken read monitoring, never trading authority.
- **My Friends** (`/my_friends`): search registered users and manage your friends list.
- **User Portfolio** (`/users/:id`): inspect another user's tracked stocks.
- **Health Check** (`/up`): Rails boot health endpoint, not a check of database or quote-provider connectivity.

See [config/routes.rb](../config/routes.rb) for the complete route definitions.

## Portfolio Proof of Concept

After [startup](../README.md#run-with-docker-compose), open
[/portfolio_examples](http://127.0.0.1:3000/portfolio_examples). This public demo is isolated from private
portfolios: it collects no account credentials, writes no holdings, and makes no
Equibles, ALVIS, or Kraken requests.

It demonstrates fictional USD holdings, decimal valuation/cost basis/unrealized
gain/loss, allocation and a disclosed concentration threshold. Use the scenario
selector to exercise missing prices, missing cost basis, and an empty portfolio.
Missing evidence is shown as unavailable rather than a fabricated complete total.
Static sample prices are not live quotes or historical performance.

The holdings table includes original quantities, unit costs, cost bases, observed
prices, timestamps, values, and allocation. Formula/provenance explanations and
accessible architecture/request-flow diagrams accompany a sanitized integration
walkthrough. Explicit loading/provider-error scenarios demonstrate unavailable
states without network calls or a successful-looking fixture fallback. Company,
sector, chart/history, performance, and benchmark features remain visibly gated
on supported fields, classifications, licensed history, and methodology.

The screen is shared Rails/Hotwire UI intended for **Hotwire Native iOS and Android
apps**, not a claim that responsive web equals a native application. Shell
builds/navigation and the remaining acceptance gates are documented below.
Real account approvals and broker trading are not established by this demo.

## Synthetic Research Policy Lab

Open `/research_demo` for an original-fixture, deterministic structured-observation
validator. It is not ALVIS output, a model integration, a backtest, or a recommendation.
It accepts only a versioned observe-only signal for a fictional instrument with
matching fresh synthetic citations and bounded expiry. Unknown fields, injected
instructions, endpoints, quantities, changed model/rule/policy versions, stale or
missing citations, and exhausted budgets are rejected with explicit reasons.
The fixed fictional evaluation clock is displayed; it is not real market freshness.

No uploaded documents, private accounts, credentials or provider payloads enter
this lab. It has no model tools, external inference call, order dispatch or money
movement path. The current [official ALVIS documentation](https://equibles.com/docs/alvis)
still describes browser research and author exports separately from REST/MCP.
Supported programmatic inference, ingestion rights, external-model consent,
licenses/privacy terms and real AI/paper evaluation remain gates, not inferred
from an accepted fixture.

## Private Synthetic Strategy Sandbox

Sign in and open `/sandbox_accounts`. Create a separate fictional USD account
with positive opening cash up to $10,000 and your current application password.
It cannot connect to Equibles, Kraken, ALVIS or a model, and does not share the
real monitoring connection. No funding, deposits, reset, shorting or leverage exists.

The fixed declarative `trend-v1` rule compares two original fictional observations:
`rise-v1` buys, `fall-v1` sells existing inventory, and `flat-v1` holds.
These are **synthetic mechanics scenarios**, not licensed historical backtests,
prospective broker paper fills, US-listed instruments, performance or live returns.
Fixture loading and its 15-minute validity window describe the simulation, not
market observation freshness. No uploaded code or caller/provider/model price is accepted.

Create a draft mandate with all five positive limits (capital, per-fill notional,
integer quantity, exposure, loss) and an expiry within 24 hours. Limits are never
unlimited when missing; capital cannot exceed $10,000, dependent monetary limits
cannot exceed capital, and quantity is 1-100. Password-confirm activation/resumption.
Only one mandate is active per account. Draft can activate or revoke; active can
pause or revoke; paused can resume or revoke; revoked cannot reactivate.
Expiry blocks new evaluations. Pause/revoke never liquidates existing holdings.

Account row locks serialize limits, reservations, fills and revocation. Stable
owner-bound UUID request identities return the original result on retry rather
than duplicating fills. Synthetic adverse slippage is 0.1%; the fee is 0.1%,
rounded upward to cents. Cash, inventory, fee-inclusive capital/exposure and
projected loss checks run deterministically outside any model.
The screen shows mandate/version/environment, fictional holdings/cost basis,
recent fills, provenance and audit events.

Orders/events are append-only in PostgreSQL as well as the application. Ordinary
account deletion is explicitly blocked for sandbox owners; a reviewed retention/
closure workflow remains unavailable. Do not treat this local audit design as
immutable against a database administrator. Real execution still needs licensed
history, strategy approvals, broker identity/product permissions, a durable
outbox/reconciliation, partial-fill/ambiguous-submission recovery, calendars,
separate credentials, paper acceptance and regulatory/live release gates.

### Original-fixture walkthrough captures

These captures are engineering demonstrations, not provider data, research
recommendations, performance evidence or live account screenshots:

- [Desktop portfolio](showcase/portfolio-desktop.png)
- [Narrow portfolio](showcase/portfolio-mobile.png)
- [Research-policy rejection](showcase/research-policy.png)
- [Private synthetic sandbox](showcase/synthetic-sandbox.png)

The local browser walkthrough exercised draft creation, password-confirmed
activation, a fictional fill, pause and terminal revocation. The sandbox has no
page overflow at a measured 320 CSS pixels; its wide fills table scrolls within
an accessible region. The optional deposit-review form also fits that width.
Its disposable database is separate
from normal development data. No paid/credentialed provider request, real broker
paper exercise, funding, public deployment or live trade was performed.

Outstanding A-E gates: actual Equibles subscription and application of the
written conditions; strategy-specific freshness/rights; Kraken owner
product/geography/developer-terms review, conventional securities API access and
actual xStocks eligibility; and future mandate/live/recovery-specific step-up
workflows. These are not marked completed or enabled by the passing fake-based
tests. Use the private-screen configuration instructions below; never substitute
a role toggle or an unverified key for these approvals.

## Equibles Private Evidence and Entitlements

Private evidence does not use the [local dashboard](#c01-real-data-stocks-and-earnings-dashboard)
key or the developer's subscription as a shared user feed. Existing unrelated Rails
credentials/master keys must not be replaced. Each owner supplies an independently
permitted API key through `/equibles_evidence`, only after encryption and the
operator's actual subscription/rights verification are configured.

[config/equibles_entitlements.yml](../config/equibles_entitlements.yml) defaults to
no approved users. An operator may add the following **only after obtaining the
underlying evidence**, using the actual owner ID and approval reference:

```yaml
shared:
  verified_users:
    "ACTUAL_USER_ID":
      approval_reference: "Actual written permission/account verification reference"
      subscription_verified: true
      paid_quotes: true
      automated_read: true
      private_display: true
      cache_storage: true
      daily_request_budget: 10
      retention_seconds: 3600
      freshness_seconds: 900
      # Optional approval expiry; use the actual reviewed expiry, not this example.
      expires_at: "2026-12-01T00:00:00Z"
```

All five approvals must be exactly `true`. Daily request budget is an integer
1-100; retention/freshness are integers 1-86400 seconds. These sample limits are
not subscription entitlements. Missing/unknown approvals disable real-data
features; synthetic demonstration remains independent.
Expired/malformed approval expiry disables access. Stored evidence retains its
original retention/approval deadline even after renewal; shortened retention or
revoked private-display rights cannot be bypassed by an older snapshot.

The private screen supports authenticated `GET` status, `PATCH` key setup,
explicit `POST /equibles_evidence/refresh` with one ticker, and `DELETE` disconnect.
Credential changes/disconnect require the current application password. Mutations
are CSRF protected; HTTPS is required except private loopback development.
Keys use the three [deployment encryption secrets](development.md#docker-and-production); stored keys
are never redisplayed and private responses use `no-store`. Equibles quote
snapshots are owner-scoped JSONB, not Rails-encrypted attributes; secure database
storage and backups separately. Kraken account payloads are encrypted.

The [client](../app/services/equibles_client.rb) uses standard HTTP/JSON libraries,
Bearer authentication, bounded five-second timeouts and zero retries.
The new evidence refresh makes **one** `GET /v1/stocks/{ticker}/quote` request.
The older direct `lookup` method retains its two-request quote/screener contract
for compatibility tests, but user-facing watchlist lookup uses only the owner's
approved retained evidence and makes no implicit network call.
Both legacy stock-list and search-result price cells explicitly say
**Unavailable**, including for old persisted prices, nulls and zeros. Licensed
quotes belong only on the owner's permitted private evidence screen.

Normalized evidence distinguishes exact provider/instrument identity, product,
currency, decimal price, provider observation time (unknown if absent), receipt
time, session/observation metadata, delay, quality and entitlement reference.
Unknown timing is never labelled real-time. Malformed/mismatched, stale, quota,
authentication and transport failures are explicit; no fictional fallback replaces
failed evidence and retained receipts are not rewritten as fresh observations.

Database locking provides per-user UTC-daily conservative quota accounting and
60-second refresh deduplication. Failed attempts consume the bounded local budget;
this is not Kraken's quota or the provider's authoritative shared-account allowance.
Access and refresh enforce retention directly. The [maintenance worker](../app/jobs/expire_equibles_evidence_job.rb)
also removes expired or unapproved evidence on a best-effort schedule. History,
corporate actions, backtesting, AI processing, screenshots/recordings, native/API
delivery, hosted display and redistribution must follow the written conditions;
none is implied by these private-display configuration flags.

Official reference: [REST API](https://equibles.com/docs/api), [authentication](https://equibles.com/docs/authentication), [paid quotes](https://equibles.com/docs/api/endpoints/prices), [company screener](https://equibles.com/docs/api/endpoints/capital), and [errors and limits](https://equibles.com/docs/api/errors).

### C01 real-data stocks and earnings dashboard

`/` redirects to `/dashboard` for both authenticated users and guests.
`/dashboard` is also the default sign-in destination. Dashboard display, stock
selection and refreshes do not require authentication. Guests receive the same
provider data and interactive charts, without reading or saving any
account-owned preferences. Preference endpoints remain authenticated.
An explicit stored destination still wins. `/market_dashboard` aliases it;
the old `/portfolio_demo` redirects there, while public fictional scenarios now
live at `/portfolio_examples`. Provider display remains **local and gated**.
A GET loads data server-side, including without JavaScript. Market-cap metrics
and ranking have been removed. The initial view uses an explicit, unranked
watchlist (`AAPL`, `MSFT`, `NVDA`, `AMZN`, `GOOG`, `GOOGL`, `META`, `TSLA`,
`BRK-B`, `JPM`), not a screener's market-cap sort. Share classes remain separate
listings. A cold initial load uses eight exchanges: exact-ticker profiles, one
`/v1/quotes` batch, five daily histories and selected-stock diluted EPS.
An initial selection outside the first five adds one history when not cached.
The selected-stock heading is a searchable symbol/company combobox. Clicking it
opens the provider-covered US stock list; typing searches symbols and company
names with a 500ms debounce. `GET /dashboard/listings` uses `/v1/listings` in
50-row pages, with explicit load-more controls, optional company names and
keyboard selection. Empty searches use `market=US`; text searches use `query`
without the incompatible market filter, then exclude international listings
and exchange-traded products. Search pages use the same bounded server-memory
cache as stock data, not a durable catalogue or full-universe bulk download.
The same endpoint has a non-JavaScript search page whose links select a stock
through `/dashboard?selected=SYMBOL`.
Selecting a stock outside the watchlist loads its own profile, quote, daily chart
and quarterly EPS in the existing detail panel without replacing the watchlist.
A completely cold detail uses four calls; a cold overview with an outside
selection uses eleven. A cold search page consumes one call. Cache hits make
no provider request or quota reservation. Missing coverage stays unavailable.
Five independently colored charts are server-rendered SVGs enhanced by Stimulus.
Range controls and keyboard/pointer cursors are independent. Charts and forms
remain usable without JavaScript. Stimulus manages preference restoration,
debounced Redis writes, cancellation and generation guards on disconnect/
reconnect. Board replacement reapplies ranges without another preference read.
A chart-led layout has a selected-stock panel,
watchlist, dated OHLC metrics and reported earnings. No Google artwork,
invented figures, OpenAI calls, trading or screener-price substitution is used.

The overview charts, watchlist, selected stock, reported earnings and standalone
listing results include a server-rendered [Data by Equibles](https://equibles.com/)
link. The [README](../README.md#data-attribution) lists the data each feature uses.

Quotes are checked every900,000ms (15 minutes) **while visible**, using a cached batch
for all ten listings plus an independently selected stock when necessary
(up to eleven symbols, within the [first 25-symbol billing band](https://equibles.com/docs/rate-limits#batch-requests)).
Hiding the page pauses the timer; a due refresh runs on
return. Requests never overlap within the widget. Provider/auth/quota/network
errors pause automatic work and explicitly mark previous figures as not current.
Refreshes do not run in background jobs. Manual refresh reloads the watchlist
through the cache, not a cache-bypassing paid request. The selected listing is
preserved even outside the watchlist.
Stock selection fetches a profile, quote, bounded daily history and quarterly EPS; changing
chart ranges is local and consumes no requests. Non-JavaScript load/selection
forms remain usable, without claiming automatic updates.
Disconnecting aborts browser delivery, not already accepted provider work; those
requests may still complete and remain counted.

The dashboard defaults off and cannot be enabled in production. Access requires
loopback or an approved development emulator and the existing transport checks.
For an authorized local account, supply `EQUIBLES_API_KEY` in the ignored
`.env.docker`. [Compose](../compose.yml) passes it and `MARKET_DASHBOARD_ENABLED`
only to `web`, not to image builds or background workers.

Set `MARKET_DASHBOARD_ENABLED=1` in `.env.docker` for the [usual startup command](../README.md#run-with-docker-compose).
To override the flag for one launch, the full-stack equivalent of
`MARKET_DASHBOARD_ENABLED=1 bin/dev` is:

```sh
MARKET_DASHBOARD_ENABLED=1 WEB_PORT=3000 docker compose --env-file .env.docker up --build -d --wait
```

When the stack is already healthy, apply a flag change with
`docker compose --env-file .env.docker up -d --wait --no-deps web`. Set the flag
back to `0` and repeat to disable it. Never print interpolated Compose configuration,
credentials or raw provider responses. A key does not authorize AI requests,
durable market-data retention or hosted redistribution.

**Shared temporary cache.** `MarketDashboardCache` uses a bounded32 MiB
`ActiveSupport::Cache::MemoryStore` inside the web process, independent of the
development environment's otherwise-disabled Rails cache. Quotes expire for
reuse after15 minutes; profiles, listing-search pages, daily history and EPS
after24 hours. Keys include environment, irreversible provider-key digest,
operation and arguments; changing the key cannot reuse another key's entries.
Cached profile/quote batches also populate per-symbol entries, so selecting an
already-loaded stock or requesting a different batch can reuse the same readings
without extra calls. Reassembled batches inherit the earliest component expiry.
Cold loads of the same cache entry are serialized to avoid duplicate concurrent
provider requests. Failed, missing and partial quote/profile responses are not
cached as successful data. Logical expiry prevents reuse, not a guarantee of
exact physical-memory erasure. The cache is shared by tabs/users served by the
same web process, and clears on restart/rebuild; separate web processes have
separate caches. No market data is put in Redis AOF, localStorage, SQL or backups.
The page reports actual provider requests, cache hits and the retained provider
fetch timestamp, rather than claiming a cache hit is a new provider reading.
Fresh entries remain usable after the daily allowance is exhausted; cold or
expired entries still obey that allowance. There is no stale-on-error fallback.
This is local transient reuse, not confirmation of durable caching, licensed
redistribution or production/hosted/mobile rights. A 15-minute cache limits reuse,
not the minimum age of a quote on first display. The local client does not request
[delayed US quotes](https://equibles.com/docs/api/endpoints/prices#live-quote)
with `delayed=true`. Before hosting, enforce the approved delay, verify attribution
and confirm that the browser's JSON quote refresh qualifies as in-product display.

When the flag is disabled, Dashboard is still a public200 page with an
operator notice; paid refresh is denied. The reviewed OpenAPI has no verified
renewal notification/webhook/stream endpoint. Visible15-minute snapshot checks
cannot promise synchronization with every provider renewal. Identical source
timestamps are not reported as newly published readings.

**Durable/browser persistence is UI metadata only.** An authenticated, CSRF-protected
`GET`/`PUT /dashboard/preferences` validates a versioned selected ticker and at
most ten chart ranges. Redis keys are environment/owner scoped and stable across
web rebuilds; browser keys use an opaque owner HMAC. Redis expires preferences
after24 hours. localStorage keeps only a dated preference envelope; expired
envelopes are rejected/deleted on the next read, not promised physically erased
while an unused browser remains closed. Local preferences restore ranges first,
otherwise Redis restores them; Redis restores selected listings for the next
cache-backed server request. UI preference writes are last-writer-wins, not a financial
ledger. No quote/history/EPS/profile text, credentials or private account payload
is persisted in either store. Storage and Redis failures are visible, not
success-shaped backups. Redis AOF (`appendfsync everysec`) and its persistent
Compose volume provide crash persistence, **not a tested independent/offsite
backup or zero-loss guarantee**. Durable licensed snapshot retention and hosted
distribution remain gated by confirmed rights; the transient process cache is separate.

Quotes retain exact ticker/USD identity, provider market/session time and receipt
time. Delayed quotes are supported and labelled; stale, malformed, wrong-currency
or future-source-time quotes are unavailable, not relabelled live. Diluted EPS
shows at most four captured discrete quarters with period end, filed date, unit
and split basis for the selected stock. Negative/zero EPS remain real values;
missing earnings are not zero. Source dates stay date-only. Latest-restated XBRL facts and today's split
basis are not point-in-time/backtest evidence, forecasts or an earnings-call
summary. Stock selection is not a holdings ledger. Fifteen-minute delayed SIP
means source lag, not a guarantee of a new provider reading every15 minutes.
Charts use up to300 daily bars within366 calendar days, not historical intraday
candles. Ranges show up to5/22/132/all captured sessions (5D/1M/6M/1Y), with
actual first/last dates. Historical changes and OHLC are dated daily-session
figures, not today's intraday changes; unavailable history draws no fake line.

Prices, financial facts and profile text remain in the response and bounded
process cache, not SQL, embeddings, sessions or browser storage. Pages use no-store and no Turbo
cache. Only quota receipts with irreversible key digest and UTC date/count are
stored through existing `ResearchSourceUsage`. Each exchange reserves capacity
atomically before networking and shares key-group accounting with REST/MCP and
queued research holds. The previous30-request ceiling is now120 requests/key/UTC
day, a bounded implementation assumption for the requested automatic dashboard.
A continuously visible tab needs roughly96 quote batches/day plus initial/detail
work before accounting for cache reuse. Warm reloads, repeated selections and
searches reuse entries without spending allowance. Cold/expired requests and remote clients can
consume additional allowance. Observed exhaustion/auth failures stop later calls;
accepted errors/timeouts keep reservations and there are no retries. A 20-second
admission deadline stops starting further exchanges; an already accepted request
may finish afterward. Database locks do not cover network work.

The 2026-11-07 quote-only polling/selection checks remain verified. The expanded
2026-11-08 dashboard rendered ten listings and five distinct colored charts;
independent5D/6M ranges, keyboard cursor inspection, metadata-only localStorage
and matching authenticated Redis state were verified in the local browser.
Clearing the browser copy recovered ranges and selection from Redis on reload.
Original synthetic UI checks verified browser-only restoration, blocked-storage
warnings and quote updates surviving range changes. The Hotwire replacement
adds explicit tests for early-edit/late-restore races and disconnected delivery.
The embedded browser was backgrounded, so this is DOM acceptance, not physical/
native-device proof.
No actual prices, earnings figures, keys or real-data screenshots are retained
in shared acceptance records.

Run UI regression tests with `npm run test:ui`; Rails preference tests cover
authentication, owner isolation, expiry, invalid/licensed payload rejection,
CSRF and explicit Redis failures. Production and development use the existing
Rails asset/Tailwind pipeline with no React bundle.
Hotwire validation:408 Rails tests/4,599 assertions,36 knowledge tests/567
assertions and29 UI tests passed. Both image builds passed. Live DOM checks
confirmed five colors, ten listings, independent ranges/cursor, metadata-only
Redis/localStorage synchronization and reload recovery, with no React import
or redundant island JSON payload.

This completes the requested local real-data dashboard, **not** C01's named
account plan/expiry verification, public hosting, mobile distribution or any
commercial launch.

### C01-C03 verification review (2026-11-07)

An explicitly authorized, read-only exercise used eight HTTPS requests, with
bounded timeouts, no retries, no redirects and no writes to the provider.
The key stayed in the ignored local environment file and was sent only in the
authorization header. No raw quotes, prices, corporate-action amounts, credentials,
account identifiers or account-specific quota counters were saved in this report
or the shared knowledge store. This exercise did not install a global key in
the application or approve an owner in the entitlement configuration.

**C01: paid quote capabilities verified; billing-plan identity still pending.**
Single-stock AAPL, exact class-share BRK-B and ETF SPY quote requests all
returned HTTP 200 with matching identities and USD currency. Observed quote
fields were `ticker`, `currency`, `price`, nullable `bidPrice`/`askPrice`, `asOf`,
`sessionDate`, `expectedSessionDate`, `stale`, `ageSeconds` and `delayed`.
The samples were marked delayed and carried source/session timestamps; they
are not real-time evidence. A successful paid endpoint and quota headers
establish capabilities, not the exact billing-plan name or its expiry.
The reviewed public OpenAPI exposes no account/subscription inspection route;
confirm the named subscription and renewal/expiry privately in the owner's
billing dashboard or with provider support.

**C02: documented contracts and bounded account coverage samples verified.**

| Surface        | Verified result / boundary                                                                                                                                                                                                                                                                                                                        |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Daily prices   | AAPL bars from November 2021 returned HTTP 200 with `date`, OHLC, `adjustedClose` and `volume`, plus pagination metadata.                                                                                                                                                                                                                         |
| Weekly/monthly | Both intervals returned HTTP 200, adding `periodStart` and `partial`. A bounded monthly query returned 61 observations from 2021-11-30 through 2026-11-06 with `hasMore: false`. This verifies that sample window, not maximum provider history or coverage of every instrument.                                                                  |
| Dividends      | AAPL returned HTTP 200 with `exDate`, `amountPerShare`, `currency`, `recordDate` and `paymentDate`. These are stored declared distributions, not guaranteed completeness.                                                                                                                                                                         |
| Splits         | AAPL returned HTTP 200 with `effectiveDate`, `numerator`, `denominator` and `priceHistoryAdjusted`. Check adjustment confirmation before combining series across a split.                                                                                                                                                                         |
| Adjustments    | Official documentation says OHLCV is split-adjusted, not dividend-adjusted; `adjustedClose` also reflects reconciled cash dividends but is not certified as a total-return series. These historical values are not automatically point-in-time backtest inputs.                                                                                   |
| Limits         | Published Free/Plus/Pro allowances are 100/10,000/100,000 requests per UTC day, shared by REST and MCP. Counted responses expose `X-RateLimit-Limit`, `-Remaining` and `-Reset`. Accepted 400/403/404 responses also count; 5xx failures return their allowance. Daily-price pagination allows at most 500 rows; batch quotes at most 25 symbols. |
| Timing/session | Published US Plus quotes are 15-minute-delayed SIP; Pro is real-time SIP. `asOf` is source time, not receipt time; session dates and `stale` remain separate. Daily-bar dates do not establish intraday execution times or a complete exchange calendar.                                                                                          |
| Streaming      | The reviewed price documentation describes snapshots, not historical intraday candles. No streaming/WebSocket route is published in the reviewed REST OpenAPI. Do not invent a streaming integration or interpret this as proof that no separately contracted service exists.                                                                     |
| Coverage       | Official docs include additional `MIC:TICKER` listings and listing currencies. Only the USD US-listing samples above were exercised; the current adapter intentionally still rejects other currencies and MIC-qualified symbols.                                                                                                                  |

Sources: [price contracts](https://equibles.com/docs/api/endpoints/prices),
[coverage](https://equibles.com/docs/data),
[OpenAPI](https://api.equibles.com/openapi/v1.json),
[plans](https://equibles.com/docs/rate-limits),
[pricing](https://equibles.com/pricing) and
[error/counting rules](https://equibles.com/docs/api/errors).

**C03: [written approvals obtained](#equibles-product-scope); published terms below describe the general case.**
Reviewed 2027-01-01 against the [December 31 terms, sections 5-6](https://equibles.com/legal/terms#pro-distribution-rights)
and [licensing guide](https://equibles.com/docs/licensing). Automated reads,
private storage and AI analysis for the subscriber alone are personal use within
plan access. Showing results to other people, even behind sign-in, is distribution.
Free/Plus do not generally include it; request written consent for prices and
figures derived from them. Active Pro permits in-product display of eligible data,
including prices and quotes at least 15 minutes old, historical daily prices and
figures calculated from them. Provide nearby, visible, followable [Data by Equibles](https://equibles.com/)
credit where links work and name Equibles in each AI answer carrying the data.
No plan, Enterprise included, permits showing end users stock prices and quotes
less than 15 minutes old, and Equibles does not give written consent for it.
Options and FINRA data require prior written consent or a written Enterprise
agreement for end-user display.
Pro does not authorize downstream APIs, feeds, databases or bulk access.
These published terms do not verify this account or the scope of prior consent.

Apply the written conditions to each dataset and delivery channel. Check the
actual account, attribution, delay, retention, backup, deletion and expiry
settings before rollout. Distinguish in-product display from downstream feeds
and inference from training. The correspondence is private; do not infer
specific terms from these general rules. Default owner lists remain empty.

### Free/Plus educational research scope

The next evaluation stage uses Free/Plus resources first; Pro is not a
prerequisite for learning or source-linked company research. These are research
inputs, not evidence that a profitable strategy exists or that the app currently
implements one.

- Free provides filings, financial/ownership research and historical/end-of-day
  prices; API/MCP daily prices are released four hours after the market close,
  with 100 shared requests per day.
- Plus adds 15-minute-delayed US quotes, delayed/indicative option-chain data,
  10,000 shared API/MCP requests per day and 100 ALVIS credits per week. Some
  forecasts are available, but are not necessarily forecasts of a stock's return
  and do not establish an execution edge.
- ALVIS is usable on Equibles' own site. Its official documentation charges one
  credit per message/follow-up and three per workflow, subject to both weekly
  and rolling five-hour limits. Deep Thinking requires Pro. There is still no
  verified public ALVIS inference API for this Rails application. That is not
  a blocker for research: REST serves data and provider-generated earnings briefs
  and insight scores, while MCP supports research with a connected assistant.
  A separate model is optional for additional synthesis, not required merely to
  display documented research outputs; its costs/permissions would be separate.
- These resources can support end-of-day research and slower hypotheses. Delayed
  quotes are not live order prices and do not support claims of reliable
  intraday execution. No historical intraday candle/streaming service, complete
  point-in-time backtest dataset or automated profitable strategy is established.
- The existing sandbox uses fictional synchronous fills. It is not a live-data
  paper brokerage, a validated backtester, or a functioning stock-order adapter.
  Learning can begin with provider-site research and a manual paper journal;
  app-based retained research and real execution retain their separate gates.
- Evaluate a written hypothesis, invalidation/risk conditions, timestamped
  evidence, realistic fills, spread/fees, subscription costs, drawdown and an
  appropriate benchmark. A single winning trade does not establish skill or
  justify scaling risk. No return or time to profit is guaranteed.

The official [screen-and-deep-dive recipe](https://equibles.com/docs/recipes/screen-and-deep-dive)
provides a concrete starting workflow: screening, ownership/insider evidence,
fundamentals/valuation and an earnings brief. The
[REST/MCP comparison](https://equibles.com/docs/mcp-vs-rest) recommends REST for
backends/dashboards and MCP for conversational exploration; they may be combined
but have overlapping, not identical coverage. The
[earnings reference](https://equibles.com/docs/api/endpoints/earnings) documents
provider-generated briefs and insight scores, distinct from invoking ALVIS.
These research surfaces are documented capabilities, not yet credential-tested
in the eight-request quote/history exercise. Validate each selected endpoint's
plan access, provenance and availability rather than treating missing ALVIS
inference access as a general lack of usable insights.

Distinguish plan access and technical coverage from the written approvals.
Verify ALVIS programmatic availability, rate limits, point-in-time history,
delistings and adjustment revisions before relying on them.

Sources: [current pricing](https://equibles.com/pricing),
[ALVIS usage and limits](https://equibles.com/docs/alvis),
[price timing and adjustments](https://equibles.com/docs/api/endpoints/prices),
and [terms](https://equibles.com/legal/terms), reviewed 2026-11-07.

## Private Connections and Read-Only Kraken Monitoring

`/broker_connections` is authenticated and owner-scoped; it never inherits social
watchlist sharing. Setup, disconnect, and elevation-review requests require the
current **application** password. Five failed confirmations lock sensitive actions
for 15 minutes without imposing a historical MFA migration on ordinary sign-in.
Elevation is a review request only: no endpoint activates paper/live execution,
orders, cancellations, funding, or transfers.

Connections use the existing PostgreSQL database and Rails encrypted attributes.
Set these independently generated secrets in the runtime environment or a secret
manager, separately from the database, before accepting credentials:

- `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`
- `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`
- `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`

Generate deployment-specific values with `bundle exec ruby bin/rails db:encryption:init`;
do not commit its output, reuse the test values, or replace the existing Rails
credentials/master key. Back up encryption keys securely; losing them makes stored
credentials and evidence unreadable. Production requires HTTPS; only private
loopback development may use HTTP.

Monitoring is **disabled by default** in [config/kraken_monitoring.yml](../config/kraken_monitoring.yml).
Before enabling it, separately verify the actual owner's product/geography
eligibility and developer terms, then record an expiring owner-specific approval
reference there. Do not treat this configuration as regulatory approval. No real
account exercise was performed as part of implementation.

The narrow [adapter](../app/services/kraken_read_only_client.rb) permits only:

| Operation                  | Endpoint                        | Required permissions               |
| -------------------------- | ------------------------------- | ---------------------------------- |
| Inspect key/account/expiry | `POST /0/private/GetApiKeyInfo` | No additional permission           |
| Balances                   | `POST /0/private/Balance`       | `query-funds`                      |
| Optional latest 50 trades  | `POST /0/private/TradesHistory` | Additionally `query-closed-trades` |

Scope inspection happens before balance/history requests on **every refresh**.
Permissions must exactly match the selected features: unknown, unverifiable,
extra read scopes, order/cancel, deposit, withdrawal, Earn, export, and WebSocket
permissions are rejected. No write operation is probed to check permissions and
there is no arbitrary endpoint proxy. Signed POST queries remain reads by their
operation semantics, not because of their HTTP method.

Use a new dedicated key per connection; a unique retained fingerprint prevents
cross-user key reuse. Row locking serializes per-key nonce generation, refresh,
and disconnect across processes. Refresh is explicit, at most once per minute,
with bounded timeouts and **zero automatic retries** (at most three requests with
history, two without). Monitoring requests remain synchronous; they do not enqueue
provider work or use an executor. The shared Sidekiq/Redis runtime handles retention
maintenance separately.
Rate-limit/provider failures are visible; previous evidence keeps its real receipt
time and a failed/stale indication. Balance source time stays unknown; trade
timestamps remain source times.

Account identity from key inspection is pinned, credentials are never redisplayed,
and application expiry is 30 days or earlier provider expiry. Disconnect waits
for an in-flight read, removes secrets and retained account evidence, and prevents
later work from reactivating the connection. The owner must also revoke the key
at Kraken; reconnecting requires a new key. Inactive/revoked/unsafe-scope keys
cannot sync.

Kraken Exchange balances are **not conventional US stock brokerage holdings**.
Provider asset/pair IDs are retained without Equibles ticker matching. All current
exchange assets are explicitly unclassified/unsupported for equity analytics and
the strategy universe; quantities are not presented as USD portfolio values.
Recent trades are not a complete ledger or investment performance calculation.
xStocks are geographically restricted tokenized exposure, not underlying share
ownership. Conventional securities brokerage API availability and actual account
eligibility remain unverified; unsupported does not mean an empty or zero account.

Official contracts checked 2026-11-05:
[key inspection](https://docs.kraken.com/api-reference/account-data/get-api-key-info),
[permissions](https://docs.kraken.com/exchange/guides/rest/api-keys),
[authentication](https://docs.kraken.com/exchange/guides/rest/authentication),
[Spot OpenAPI](https://docs.kraken.com/openapi/spot-rest.yaml), and
[xStocks differences](https://support.kraken.com/articles/getting-started-with-xstocks).

## Optional Deposit-Information Review

`/deposit_information` is an authenticated owner-only review/status screen.
Its password-confirmed check makes **no Kraken request** and never grants authority.
[config/kraken_deposit_information.yml](../config/kraken_deposit_information.yml)
defaults off with no approved owners; even a local review entry cannot activate
an operational adapter. No deposit key, address, payload or funding credential
is collected or stored.

Official legacy contracts and exact key/account/scope/expiry and monetary fields
have offline validators. Legacy `DepositAddresses` does not explicitly identify
the asset/network or whether a memo/tag is mandatory, so no actionable destination
is shown. Missing minimums/fees never become zero, and valid-looking addresses
are still non-actionable. Funding Beta needs its own review; this is not a claim
that it cannot support the feature. A future adapter must independently verify
the exact owner/account/product/asset/network and force address creation off.
Deposit-information rights do not authorize bank debits, wallet transfers,
withdrawals, AI funding or conventional securities funding.

## Hotwire Native Clients

See [native/README.md](../native/README.md) and the reproducible
[native smoke evidence](../native/smoke/README.md).

- iOS: actual HotwireNative 1.3.1 project at
  [FinancialTracker.xcodeproj](../native/ios/FinancialTracker.xcodeproj), built with
  Xcode 26.5 / Swift 6.3.2. Four URL-policy tests and an isolated simulator
  fixture-navigation smoke pass; native push/back and external-link rejection
  were exercised, not merely a responsive-browser preview.
  A separate real-Rails anonymous smoke passed protected-route redirects and
  public research navigation. The signed-in follow-up stopped after two UI-test
  selector/focus failures: no successful signup, sign-in, sign-out or authenticated
  session continuity is claimed. See the [disposable Rails smoke record](../native/smoke/disposable-rails.md).
- Android: actual Hotwire 1.4.0 Gradle project and wrapper are present. Build
  validation stops at missing Java/JDK and Android SDK; no Android build/device
  success is claimed.
- Both consume public versioned `/configurations/ios_v1.json` and
  `/configurations/android_v1.json`, with bundled defaults. Configuration changes
  navigation, not authorization. Rails sessions and password checks remain required.
- Local iOS simulator uses `127.0.0.1:3000`; Android emulator uses
  `10.0.2.2:3000`. Current development clients reject cross-origin navigation and
  invalid/non-loopback configuration. Real-device/LAN/remote access needs reviewed
  HTTPS, not a public tunnel or broker-key relay.
- No custom bridges, execution/scheduling on phones, store submission or real-device
  approval is implied. Authentication/session, recovery and private-device acceptance
  must be recorded separately from public fixture navigation.

```sh
swift test --package-path native/ios/URLPolicy
ruby native/test_configuration.rb
# Once an appropriate JDK and Android SDK are installed/configured:
cd native/android && ./gradlew :app:testDebugUnitTest :app:assembleDebug
```
