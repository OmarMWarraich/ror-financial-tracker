# Earnings research

[Quick start](../README.md) | [Storage](#research-storage-and-exact-vector-queries) | [Retrieval](#m3-temporal-and-hybrid-retrieval) | [Chat](#m6-authenticated-research-chat) | [Disposal and restore](#m8-expiry-dependency-invalidation-and-restore-quarantine) | [Offline evaluation](#m9-offline-acceptance-and-gated-rollout)

These notes follow the research milestones from design through offline evaluation.
Each checkpoint describes its own scope. The chat uses fictional evidence; offline
results do not establish live answer quality, market performance or approval for
paid requests. See [database operations](development.md#postgresql-vector-foundation)
before changing PostgreSQL or pgvector.

## M0 research pilot specification

Decision date: 2026-11-07. This is the original specification for M1-M9,
**not an enabled feature or authorization for paid calls**. See the
[offline evaluation](#m9-offline-acceptance-and-gated-rollout) for measured results.
No CopilotKit dependency, React rewrite, autonomous browsing, portfolio writes,
broker credentials, order execution or promised investment return is in scope.

### Scope and baseline (M0-01, M0-06)

The first workflow is `latest_earnings_v1`: one exact listed company, its latest
concluded earnings call, results, outlook, risks and dated source links, with at
most three follow-up turns about that company/call. A fourth follow-up requires
a new conversation and budget check; daily ceilings still apply. Changing company/period requires a new
workflow selection. Questions outside scope receive an explicit explanation.
Research tools initially permitted for review are `GetEarningsCallEvent`,
`GetEarningsBrief` and `GetEarningsCallTranscript`; no other discovered tool is
implicitly authorized. An older approved brief must never stand in for the
latest call. If the bounded transcript pages are insufficient, report incomplete
coverage rather than implying the entire call was read.

Build the non-vector baseline first: exact owner/company/period/rights filters,
latest-event resolution, a directly selected brief or transcript, and PostgreSQL
full-text search for relevant passages. Return source IDs/line or turn references,
source and publication times where known, fiscal period, retrieval time and
coverage limitations. Raw financial figures must remain distinct from model
interpretation. Vector retrieval must use the same eligible corpus and filters.
Retain the simpler baseline unless hybrid retrieval improves recall@5 by at
least 5 percentage points without degrading citation/temporal correctness and
still meets latency/spend limits. No embeddings are required for an exact-period
document lookup.

### Acceptance targets, not measured results (M0-04)

These are conservative application ceilings/targets, not provider entitlements.
They must be enforced by M5 and verified by M9 before live rollout. Users may
lower ceilings, never increase them. Each follow-up is separately budgeted and
also counts toward daily/conversation ceilings.

| Area                    | Initial acceptance contract                                                                                                                                                                                                                                                                                                                            |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Test corpus             | 24 original synthetic documents, 4 fictional companies x 3 fiscal periods x 2 document types; at least 120 passages, 2 owners, plus revision/expiry/unknown-time variants. No copied proprietary transcripts in CI.                                                                                                                                    |
| Evaluation set          | 40 fixed questions: 20 supported, 10 missing/conflicting/out-of-scope, 10 temporal/adversarial; preserve expected evidence IDs and availability times.                                                                                                                                                                                                 |
| Retrieval               | Recall@5 >=90% on supported questions; 100% exclusion of other-owner, revoked, expired and future-known evidence in boundary cases. Full-text baseline and vector/hybrid use identical corpus/query sets.                                                                                                                                              |
| Answers                 | All material factual claims cite supplied evidence; >=95% claim-level support on human-reviewed evaluation, with zero wrong-company/quarter answers and zero invented numeric claims. Unsupported cases abstain or identify the gap. These are release criteria, not automatic guarantees.                                                             |
| Latest-period freshness | Re-resolve latest call metadata if older than 15 minutes; the actual source quarter/date remains explicit. Never require old-but-valid historical statements to masquerade as fresh observations.                                                                                                                                                      |
| Context and output      | User message <=2,000 tokens; each model input <=10,000 tokens; cumulative model input <=12,000 tokens/run, output <=4,096 tokens/run including billable reasoning. Reject/trim safely before dispatch; no silent historical-context truncation.                                                                                                        |
| Loop/network            | <=4 model requests and <=6 provider data-tool calls/run; <=2 transcript pages of <=50 turns each; 90-second total run deadline; per-request deadlines cannot exceed remaining time. No automatic charged-run replay.                                                                                                                                   |
| Concurrency             | 1 active run/owner, 2 active application-wide; Equibles calls sequential within each run. These app limits do not replace the provider's shared account limits.                                                                                                                                                                                        |
| Equibles quota          | <=30 research calls/owner/UTC day, or the smaller verified allowance/remaining capacity after existing REST/MCP use. Accepted error responses can consume quota. External clients share capacity: local reservations cannot guarantee their remaining quota.                                                                                           |
| Spend                   | <=$0.05 reserved/run, <=$0.20/conversation, <=$0.50/owner/UTC day and <=$1.00/application/UTC day across inference and embeddings; reserve/reconcile atomically. Live authorization remains off.                                                                                                                                                       |
| Ingestion               | <=20,000 embedding input tokens/owner/UTC day; <=800 tokens/passage and <=50 overlap; count ingestion and query embeddings in the same spend ledger. No whole-database embedding.                                                                                                                                                                      |
| Latency                 | Offline fixture workflow p95 <=2 seconds; authorized live pilot target first visible progress <=1 second and final answer p95 <=45 seconds over >=20 runs; 90-second deadline is mandatory even if targets fail. Measure cold/warm runs separately.                                                                                                    |
| Disposal                | Every retrieval excludes expired/revoked material at its validity check, even if cleanup has not run. Target deletion of primary text/vector/derived-cache rows within 15 minutes with a 5-minute scheduler; measure worker outages explicitly. Recheck before model egress/publication. No instantaneous backup, disk-page or provider erasure claim. |
| Pilot retention         | Original synthetic corpus/chat/evaluations <=30 days; synthetic backup retention <=7 days. Real-source text/vector/answer/cache/backup retention remains disabled until provider-specific permission defines deadlines.                                                                                                                                |

### Provider selection and unresolved gates (M0-02, M0-03)

Selected design candidates, verified against public documentation on 2026-11-07:

| Purpose    | Selection and documented limits                                                                                                                                                                                                                                          | Published standard USD price                                                                                                            |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------- |
| Inference  | OpenAI Responses API, pinned `gpt-5.4-mini-2026-03-17`; 400,000 context window, 272,000 maximum input, 128,000 maximum output. Supports streaming, function calls and structured outputs. Start with low reasoning; the much smaller application ceilings above prevail. | Per 1M tokens: $0.75 input, $0.075 cached input, $4.50 output; regional processing adds 10% and is not included in this pilot estimate. |
| Embeddings | OpenAI `/v1/embeddings`, `text-embedding-3-small`; 1,536 dimensions, documented 8,192-token maximum input. Default 1,536 dimensions and cosine distance validated locally in M1; target deployments must recheck compatibility/restore.                                  | $0.02 per 1M input tokens; no inference output charge for embeddings.                                                                   |

Use one inference provider first, with no silent model/provider failover.
GPT-5-mini was considered but its current model page marks it deprecated; it is
not the selected pilot model. Claude/Anthropic remains a future alternative,
requiring its own access, price, retention, adapter and evaluation review.
No exact paid-account model access, rate tier, billing cap, regional routing,
or zero-data-retention approval has been established here.

At the full run ceilings, uncached inference costs
`12,000 * $0.75/1M + 4,096 * $4.50/1M = $0.027432`.
The entire 20,000-token daily embedding allowance adds $0.0004. These estimates
exclude tax, currency conversion, Equibles subscriptions, hosting, optional
provider tools and future price changes; no caching discount is assumed.
Revalidate prices before enabling calls. Reserve worst-case cumulative tokens
and retain uncertain charges after timeout/cancellation until reconciled;
local budgets are not a guarantee of the provider's final invoice.

Embedding provenance must include model ID, dimensions, chunker/normalization
version and source revision/hash. Never compare vectors from incompatible
versions; re-embedding is a separately budgeted migration, not an overwrite of
historical availability times. The embedding model has no dated snapshot listed;
detect/review service changes and retain that limitation in evaluations.

Proposed request policy: foreground Responses requests with explicit
`store: false`, no provider conversation/file/vector-store state, no background
mode and no hosted tools. Request in-memory rather than extended prompt caching
where supported and verify the actual model settings in M4. This is **not**
a zero-retention claim: OpenAI documents default abuse-monitoring retention
of up to 30 days, subject to legal/safety extensions; optional Zero Data
Retention/Modified Abuse Monitoring requires approval. Responses normally
stores application state for at least 30 days unless the storage control is
used; embeddings has no application state retention but still has default
abuse monitoring. Prompt caching has separate retention controls. API data is
not used for training by default unless opted in. Account settings and the
applicable service agreement must be checked before approved content is sent.

| Material/action                                   | Evidence and decision                                                                                                                                                                                                                                                                       | What unlocks live use                                                                                                                                                               |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Original synthetic fixtures, local fake inference | Safe implementation/test starting point; no external calls or proprietary corpus needed.                                                                                                                                                                                                    | M1-M9 offline work may proceed now.                                                                                                                                                 |
| Earnings event/brief/transcript read              | Published REST/MCP research tools exist; earlier quote probes do not prove earnings access for this account or exact plan identity. Free/Plus first; no automatic Pro upgrade.                                                                                                              | Verify account plan, actual endpoint/tool availability and smallest bounded contract probe after review.                                                                            |
| Transcript/brief text storage and full-text index | Exact permitted duration, scope and source-specific exceptions are unresolved.                                                                                                                                                                                                              | Written terms/support clarification covering this private app, text, indexes, caches and deletion.                                                                                  |
| Embeddings of source text and queries             | Embeddings are derived source artifacts; vector storage and sending text to an embedding service are distinct permissions. Neither is implied by quote-only entitlements.                                                                                                                   | Approval for derivatives, OpenAI processing, storage/expiry and versioned re-embedding.                                                                                             |
| Inference egress                                  | Source excerpts, ticker/period and minimized research questions only are proposed; **real-source egress remains disabled pending recorded permission scope**. No API keys, passwords, broker credentials, account IDs, holdings, trade history or unrelated user records in prompts/traces. | Source processing permission plus owner-approved OpenAI account, spend, retention/region and request settings. Synthetic paid tests also need explicit account/spend authorization. |
| Derived answers/private display                   | Public terms describe supported AI clients but do not settle this app's exact Free/Plus derived-output retention/use case. Attribute Equibles beside citations; no promised returns.                                                                                                        | Clarify private-owner use versus showing data/answers to reviewers or other users; record dataset exceptions and retention.                                                         |
| Public/multi-user redistribution                  | The [C03 review](features.md#c01-c03-verification-review-2026-11-07) distinguishes attributed in-product display under active Pro from private use, restricted data and downstream access.                                                                                                  | Verify the account, datasets, delay, attribution and delivery method. Obtain written consent where required; otherwise keep this surface off.                                       |
| Backups, logs and revocation                      | No agreed real-source backup window or restore erasure procedure; local deletion cannot remove provider logs/backups.                                                                                                                                                                       | Approved deadlines for raw text, vectors, derived answers/caches/logs/backups and post-restore deletion replay; M8 verification.                                                    |

Approval details still to record (no support request sent by this app):
for a single-owner educational
Free/Plus Rails app, may event metadata, transcripts and approved briefs be
retrieved via MCP/REST, cached and full-text indexed; embedded by OpenAI and
stored in PostgreSQL; sent as bounded excerpts to OpenAI under the documented
default logging policy; and summarized with Equibles attribution? Specify allowed
retention for each raw/derived/backup artifact, expiry/revocation obligations,
dataset exceptions and whether private reviewer access changes the license.
If Free/Plus cannot cover a particular action, request its exact restriction
and available alternative, rather than assuming a wholesale plan upgrade.

Permission update received 2026-11-07: the user reports that Equibles permission
has been granted. This records the user's confirmation, not independent review
of a provider approval. The approved actions, applicable plan/datasets, retention
and backup conditions, approval reference and actual approval date have not been
provided. The matrix above identifies those unrecorded details; it does not
assert that Equibles denied permission or that every action was approved.

M0-01/04/05/06 are specified. **M0-02 remains partial** (selection/public facts
complete, account controls and approved egress unverified); **M0-03 is partial**
(permission reported, exact scope and conditions still to record). No paid
inference or embedding call was made, and existing entitlements remain
default-disabled. This report alone does not authorize public redistribution,
set retention periods, enable model egress or establish OpenAI account/spend
approval. Offline original-fixture work can continue.

Sources: [inference model](https://developers.openai.com/api/docs/models/gpt-5.4-mini),
[deprecated alternative](https://developers.openai.com/api/docs/models/gpt-5-mini),
[embedding model/pricing](https://developers.openai.com/api/docs/models/text-embedding-3-small),
[embedding dimensions/limits](https://developers.openai.com/api/docs/guides/embeddings),
[API data controls](https://developers.openai.com/api/docs/guides/your-data),
[prompt caching](https://developers.openai.com/api/docs/guides/prompt-caching),
[Equibles research documentation](https://equibles.com/docs) and
[Equibles terms, sections 5-6](https://equibles.com/legal/terms).

### Dependency order and permitted parallel work (M0-05)

```text
M0 scope/thresholds ---------> offline fixtures + non-vector baseline
M0 model selection ---------> M4 model/tool adapters (stubbed first)
M0 real-data permissions ---> any real-source ingestion or external model egress
M1 restored pgvector DB ----> M2 vector ingestion ---> M3 indexed retrieval
M4 adapters + M5 limits ----> any authorized paid agent run
M5 durable owner/run state -> M6 authenticated streaming
M3 + M4 + M5 + M6 ----------> M7 end-to-end research workflow
M8 tested disposal --------> retention of licensed source/derived material
M9 verifies each slice ----> feature-flagged pilot acceptance
```

Non-vector M3 behavior, original fixtures, fake-provider evaluations and UI
scaffolding need not wait for pgvector or external permissions. M1 can be
prepared/tested in an isolated restored database independently. M8's schema and
expiry guards must be designed with M2, not added after licensed data is stored.
M9 testing accompanies each workstream, rather than beginning only at the end.
All dependencies above are prerequisites, not evidence that the slices exist.

## Research storage and exact vector queries

The existing relational database now also contains:

| Model/table                                                | Stored identity and lifecycle                                                                                                                                                                                                                                                                                                             |
| ---------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `ResearchDocument` / `research_documents`                  | Owner, provider/source kind/stable source ID, issuer/instrument and exact listing identity, fiscal year/period, citation URL, entitlement reference, rights deadline, revocation, current revision and ingestion generation.                                                                                                              |
| `ResearchRevision` / `research_revisions`                  | Source revision ID, immutable content/checksum and temporal/source provenance, pending/ready/failed indexing state, supersession, event/publication/known-available/first-received/verified/indexed times, freshness deadline, retention expiry and revocation. Unknown source availability remains null, not invented from receipt time. |
| `ResearchPassage` / `research_passages`                    | Revision/owner, preprocessing and chunker versions, passage position, character/line spans, speaker, token count, immutable text/checksum and generated English full-text vector.                                                                                                                                                         |
| `ResearchEmbeddingSpace` / `research_embedding_spaces`     | Owner, provider/model/model version, 1,536 dimensions, cosine metric, preprocessing/chunker versions and building/active/retired state.                                                                                                                                                                                                   |
| `ResearchEmbedding` / `research_embeddings`                | Owner, passage, space, input checksum, matching preprocessing/chunker versions and `vector(1536)`.                                                                                                                                                                                                                                        |
| `ResearchIngestion` / `research_ingestions`                | Owner-scoped idempotency key, allowlisted source selectors, stage/error, source request count, short claim lease and generation fence. No credentials or source text in the job arguments.                                                                                                                                                |
| `ResearchEmbeddingAttempt` / `research_embedding_attempts` | Durable batch/generation identity, UTC budget date, reserved/actual tokens and nanodollar costs; reserved/dispatched/settled/uncertain/released outcome.                                                                                                                                                                                  |
| `ResearchRetrieval` / `research_retrievals`                | Owner/space, query digest (not raw question), immutable exact selectors and idempotency key, bounded latest-event metadata, selected passage IDs/fingerprints, deadline and status. Query and ingestion attempts share one budget ledger.                                                                                                 |

Neighbor **0.6.0** supports the locked Ruby 3.3/Rails 7.1 stack; newer 1.x requires
Rails/Active Record 7.2 or newer and is intentionally not selected.
The [migration](../db/migrate/20261107060000_create_research_storage.rb) enables and
verifies pgvector 0.8.1 per database. It does not replace existing tables.
The canonical SQL schema retains both original ledger triggers and the new
embedding-space identity trigger; do not convert it to Ruby schema format.

Composite foreign keys enforce ownership all the way from document to vector,
and bind each embedding to its passage checksum and space's chunking versions.
PostgreSQL also verifies SHA-256 text checksums, passage bounds/line ranges,
token bounds, nonzero vectors and a single active space per owner. The database
vector type enforces 1,536 finite float32 values; other dimensions require an
explicit schema/index review. pgvector 0.8.1's `vector` HNSW/IVFFlat indexes allow
up to 2,000 dimensions, so 1,536 fits without half-precision conversion.

Create a new building space for any model/version/preprocessing/chunker change.
The unique `(space_id, passage_id)` key supports resuming missing work without
duplicate embeddings. `activate!` refuses empty/incomplete eligible coverage,
retires the previous active space and activates its replacement transactionally,
without deleting old rows. Space identity is immutable in both Rails and SQL.
Ordinary ORM research writes, cutover and vector reads share the owner row lock;
future bulk ingestion/disposal writers must take that same lock. Do not hold it
across network/model calls.

The M2 [schema extension](../db/migrate/20261107070000_add_research_ingestion.rb)
starts every new revision as `pending`. Retrieval requires `ready`, the document's
current revision, no supersession, and valid retention/availability. Existing text
is not automatically declared indexed. The composite current-revision foreign
key also prevents pointing to another document or owner. Publication/orchestration
must be verified separately; these tables alone do not enable provider access.
The selected local tokenizer is `tiktoken_ruby` 0.0.17 (`cl100k_base`); the official
`openai` SDK is pinned to 0.120.0, with URI 0.13.3 for its parser compatibility.

`space.nearest(query_vector, limit: 5)` is an exact-cosine storage primitive,
not the complete M3 retrieval policy or an authorization API. It validates inputs,
uses only that owner's active space, and excludes revoked, currently expired or
unknown/future-available evidence. Historical availability cannot bypass current
retention/rights expiry. It follows the published current revision, but does not select the latest event, implement
full-text/hybrid ranking or authorize a provider request. Those remain separate
M3/workflow gates; no research controller, paid call or real-source ingestion
was enabled by M1. Metadata references do not themselves establish permission.
User deletion is restricted while research documents/spaces remain; reviewed
M8 disposal must handle text, vectors, derived material and backups explicitly.

Validated locally: SQL migration, Rails vector round-trip/distance order,
cross-owner/checksum/version constraints even with model validations bypassed,
invalid vectors, retention/availability boundaries, deliberate version cutover,
normal relational transactions/rollback and surviving ledger triggers.

## M1 index decision and repeatable benchmark

[bin/research-vector-benchmark](../bin/research-vector-benchmark) refuses non-test
environments/databases and creates only original synthetic evidence in a rolled
back transaction. It uses 24 documents, 120 passages, two owners, 1,536 dimensions
and 20 exact-company/period-filtered queries. Independent Ruby cosine calculations
verify exact top-five ground truth. ANN query plans are checked to ensure the
requested index was actually exercised; forced planner settings are
transaction-local. All returned IDs must satisfy the same owner/company/period
filters. Generated records and trial indexes are rolled back; the script refreshes
test-table statistics afterward.

```sh
docker compose --env-file .env.docker --profile test run --rm test \
  bash -ec 'bundle exec ruby bin/rails db:prepare && bundle exec ruby bin/research-vector-benchmark'
```

Sample standalone local result, 2026-11-07 (warm cache; SQL candidate IDs only):

| Search                      | Filtered recall@5 | Query p95 (ms) | Index build (ms) | Extra index bytes | Relational-query p95 with index (ms) |
| --------------------------- | ----------------- | -------------- | ---------------- | ----------------- | ------------------------------------ |
| Exact cosine                | 1.00              | 1.183          | none             | 0                 | 0.187 baseline                       |
| HNSW, `ef_search=40`        | 0.77              | 1.438          | 37.000           | 991,232           | 0.198                                |
| IVFFlat, 10 lists / 1 probe | 0.32              | 1.235          | 22.063           | 1,073,152         | 0.161                                |

Stored vector payload was 737,760 bytes, excluding other columns/indexes.
**Keep exact search; no persistent HNSW/IVFFlat index is installed.** The trial
ANN settings missed filtered neighbors without making this small workload
faster. Higher search/probe settings can improve recall but need their own
measurements; this is not a general claim against ANN. Timing/index-build
variation is expected. These warm-cache, local, small-sample measurements do not
include embedding generation, Rails workflow/answer latency, concurrent ingestion,
production I/O contention or a claim that all M0/M9 acceptance targets passed.
Rerun on representative permitted growth/load before adopting an approximate
index; measure filtered recall, latency, space/build/write cost and relational
impact again rather than relying on these sample numbers.

M1 is verified locally: the full container suite passed 238 tests / 3,063
assertions with two parallel workers; eager loading and production image build
passed. The rebuilt web/worker/scheduler are healthy and sign-in remains available.
M2 ingestion and later RAG/agent/disposal work are not included. No live provider
or paid inference/embedding request was made.

## M2 permission-aware ingestion and embedding

M2 is a Rails/Active Job backend, not a new chat UI or model-agent runtime.
[Research::Ingestor](../app/services/research/ingestor.rb) enqueues only an ingestion
ID and exposes `pending/fetching/chunking/embedding/ready/failed` progress and
allowlisted error codes. Owner-scoped request keys reject changed selectors;
duplicate jobs skip completed work. `request.resume!` explicitly resumes failed
or expired-lease work, preserving fetched revisions, chunks, settled vectors and
quota usage. It refuses uncertain/dispatched embedding attempts pending operator
reconciliation; never assume a timeout was free or resend it automatically.
Uncertain batches also block a different request key for the same space/passages.

The initial source allowlist is deliberately small:

- Original `SYNTH:ALPHA`, FY2026/Q3, versions `v1/v2`, transcript/brief fixtures.
  These are fictional/public demonstrations. Their deterministic SHA-256 vectors
  test indexing/ownership only; they are **not semantic embeddings or real research**.
- Owner-private Equibles exact-period speaker transcripts and earnings briefs.
  Filings, arbitrary URLs/uploads, chats, account data and unreviewed datasets are
  rejected. There is no silent fallback from a missing transcript to a brief.

[config/research_ingestion.yml](../config/research_ingestion.yml) defaults to empty
`approved_owners`; quote permissions and a populated key do not approve research.
An authorized operator must record each owner's non-secret approval reference,
exact `listings`/`source_kinds`, current offset-bearing `expires_at`,
`retention_seconds` (1..2,592,000), `freshness_seconds` (1..86,400 and no longer
than retention), and `daily_source_requests` (1..30). Every flag in
[Research::Policy::REQUIRED](../app/services/research/policy.rb) must be explicitly
true: verified subscription, automated reads, text/vector storage, private
display, OpenAI processing/account access, OpenAI retention and backup retention.
`historical_storage` is opt-in, not implied. Never insert credentials into this
file. Current reported permission still lacks the M0 scope/reference/retention
details; **no real-source ingestion or paid request was enabled or executed**.
Production disposal/backup controls remain an M8 operational gate, not something
these approval flags implement.

The source adapter reads only fixed HTTPS Equibles endpoints using the owner's
encrypted `EquiblesConnection` key, not a global `.env` fallback. It validates
exact ticker/fiscal period/event ID, tombstones, available materials and page
consistency. `hasTranscript` controls access, not the nullable document ID;
partial/presentation-only/filed-summary records are rejected. At most two pages
of 50 turns are fetched; longer or inconsistent calls fail explicitly rather
than being presented as complete. Briefs use exact period filters and reject
retired/renamed listing notices. `US:TICKER` means US presentation identity, not
a verified issuer CIK/MIC; MIC-prefixed requests require exact returned identity.
API citation URLs may require provider authentication.

Each source request reserves the existing owner connection's UTC quota before
dispatch, sharing accounting with quote refreshes. The configured allowance
counts local quote/research usage conservatively, not external MCP/dashboard
clients on the same provider key. A request has at most three source calls total,
including failed/resumed attempts. Requests have no automatic retry/redirect,
a five-second total timeout and 256-KiB response cap; normalized content/provenance
also has a 256-KiB input cap. Busy connection locks fail without quota consumption.

Normalization preserves UTF-8/NFC text, speaker/role/unknown attribution,
turn/section/audio references, fiscal context, corrections and source dates.
Brief comparison objects remain literal provider JSON sections, not invented
prose. Citation lines/characters refer to the normalized representation; provider
turn indexes are retained separately. Canonical provenance and content determine
the revision fingerprint; refetch receipt time cannot extend old retention.
Empty/malformed/control-bearing content, known secrets and recognizable
credential fields are rejected before storage/egress. `cl100k_base` counts tokens
locally, including literal special-token strings; passages are at most 800 tokens,
with at most 50 overlap within the same speaker/section and valid character bounds.

The official OpenAI SDK posts only to `/v1/embeddings`, batches at most four
passages, disables retries/logging/raw-body retention and uses a five-second
timeout plus a 1-MiB streamed response cap. It supplies an explicit HTTP
idempotency header; **local receipts/fences**, not an assumed provider deduplication
guarantee, prevent replay. Count/index/model/usage and finite, nonzero, float32-safe
1,536-dimensional vectors are checked before transactional persistence. The
embedding space uses `text-embedding-3-small` as both model and declared version;
this is not a separately verified internal weights snapshot. There is no model
fallback, hosted file/vector store, inference or `store` option on this API.

Embedding attempts reserve tokens and costs before dispatch: 20,000 tokens per
owner/UTC day, $0.05/request, $0.50/owner/day and $1/application/day. Nanodollars
preserve the selected $0.02/1M-token price. Pending/uncertain dispatches retain
their reservation; known usage is reconciled even when publication is rejected.
Unexpected over-reservation usage is recorded and rejected, not hidden.
M3 query embeddings and M4/M5 inference join this accounting, including unused
durable run holds, rather than receiving an independent allowance. This is
application accounting, not verified billing, taxes or provider account caps.

Owner/document/request generations fence every phase; permission, credential
identity, revocation and expiry are rechecked before each external call and
publication. No database transaction/owner lock spans a provider/model call.
New accepted corrections immediately supersede the old current revision, so
failed indexing cannot silently serve stale text as current. Only complete
vectors publish `ready`. Historical text/vectors are retained only when permitted;
otherwise old revisions are physically removed. Deleted/expired/revoked or
previously deleted revision fingerprints are not automatically recreated.

Equibles schemas do not supply publication/known-available instants for these
sources: they stay null. Placeholder call dates are not confirmed event times.
Consequently the existing strict storage query excludes those sources until M3
defines a labelled current-research policy; M2 readiness is not point-in-time RAG,
latest-event resolution, hybrid retrieval or answer-quality acceptance.

An original offline worker exercise can be enqueued from a trusted Rails console:

```ruby
owner = User.find(owner_id)
space = owner.research_embedding_spaces.find_or_create_by!(
  provider: "synthetic", model: "fixture-1536", model_version: "sha256-v1",
  preprocessing_version: Research::Chunker::PREPROCESSING,
  chunker_version: Research::Chunker::VERSION
)
request = Research::Ingestor.enqueue!(
  user: owner, space: space, request_key: "original-alpha-2026-q3",
  provider: "synthetic", source_kind: "earnings_transcript",
  listing_identity: "SYNTH:ALPHA", fiscal_year: 2026, fiscal_quarter: 3,
  fixture_version: "v1"
)
# After the worker completes:
request.reload
raise "Index not ready: #{request.error_code || request.state}" unless request.state == "ready"
space.activate! if space.reload.state == "building"
```

Real embeddings additionally require a server-managed `OPENAI_API_KEY`; Compose
accepts it optionally from the ignored `.env.docker` without auto-copying `.env`.
Do not configure it or authorize private material merely to run these fixtures.
Offline tests exercise the real SDK with original fake HTTP replies, source
pagination/limits, exact token thresholds, resume/dedup, quota/spend contention,
corrections, revocation/deletion/expiry during calls and SQL ownership constraints.

Local M2 validation, 2026-11-07: **269 tests / 3,352 assertions** passed with
two workers; production image/assets and running-image eager loading passed.
Isolated restore verified every public table/index, original ledger triggers
and populated 1,536-dimensional vectors. The actual Sidekiq worker persisted an
original fixture, two vectors and valid exact retrieval with zero external
calls/spend; its temporary owner/corpus/receipts were then removed. The stricter
benchmark returned exact recall@5 1.00/p95 1.731 ms with no persistent ANN index.
Web/worker/scheduler and sign-in are healthy. This verifies local implementation,
not live provider acceptance or complete RAG/agent behavior.

## M3 temporal and hybrid retrieval

`Research::Retriever` implements Rails-owned retrieval/context preparation, not
a chatbot or inference/agent runtime. It uses the same owner-scoped M2 corpus,
permissions and budget ledger; private access still defaults off.

- **Time/provenance:** eight UTC clocks distinguish event, publication,
  knowability, first receipt, last source verification, indexing, relevance
  recheck and deletion. Original offsets and raw date-only/placeholder values
  survive; missing instants stay null. Immutable timestamp basis/confidence and
  ingested UTC proof prevent a changed timestamp from proving historical access.
  Legacy rows are not backfilled with invented provenance.
- **Reverification, not renewal:** a successful unchanged-source fetch updates
  verification/freshness only, never first receipt, knowability or deletion.
  Replaying an already-ready ingestion performs no fetch and cannot refresh it.
- **Modes:** `current` accepts labelled unknown publication/knowability, not
  future-dated evidence. `as_of` requires historical permission and a confirmed,
  revision-specific known-time proof at/before the explicit offset-bearing
  cutoff. It selects the then-known version even if downloaded/indexed later.
  Unknown or tied restatement histories conservatively block the document;
  failed/newer versions cannot cause an older revision to masquerade as valid.
- **Relevance vs retention:** current earnings need a fresh source recheck;
  latest earnings need freshly resolved authoritative metadata (at most 15
  minutes, capped by owner policy). Filings are not aged out solely by event
  age. Quote rules use observation age (120 seconds), and company-fact rules
  have no blanket age cutoff; these two rules do not add ingestion connectors
  or expand the currently allowed corpus. Hard rights/revocation/retention
  always apply, including shortened current policy limits. Stale text remains
  distinct from text that must be deleted; physical disposal/backups remain M8.
- **Database eligibility first:** owner, active/versioned hybrid space, exact
  provider/listing/presentation-instrument, fiscal period, source kind,
  approval reference, current rights, lifecycle and temporal mode are filtered
  before ranking. M1 `nearest` stays a strict storage primitive, not this
  application query interface. Complete indexing can activate a space even
  when publication history is unknown.
- **Keyword baseline and optional hybrid:** generated English `tsvector`/GIN,
  `websearch_to_tsquery` and `ts_rank_cd` supply keyword ranking. Explicit
  `strategy: "hybrid"` adds exact cosine candidates with distance <=0.5
  (similarity >=0.5), fused with reciprocal ranks `1/(60 + rank)` per channel.
  Each channel is capped at 100 candidates; equal checksums are deduplicated.
  Optional recency breaks fused-score ties using known dates, not receipt.
  Materialized eligible rows/distances prevent a future ANN index from
  truncating this exact baseline. Queries have a five-second SQL timeout,
  restored transaction-local settings, and deterministic ID tie breaks.
  **Keyword is the default:** M0's required hybrid quality gain is not proven
  by fixture tests or ANN timings; adoption/evaluation remains M9.
- **Latest earnings:** resolve the fixed REST investor-event listing first,
  including uncaptured/tombstoned events, then verify the exact event/period.
  A bounded 50-event window, future events, ordering/count/identity failures,
  placeholders, unknown dates or missing material produce explicit absence or
  errors. Select only a matching latest-event brief, otherwise its complete
  exact-period transcript. Never use an older brief or derive "latest" from
  the ingested corpus. At most two metadata requests share the existing owner
  quote-account quota; no app-wide provider-key quota guarantee is implied.
- **Bounds/accounting:** queries <=500 cl100k tokens, <=2,000 characters and
  <=4,096 bytes; context <=6 passages, <=6,000 actual serialized JSON tokens
  (default 4,000), <=64 KiB, request deadline 90 seconds. Context includes IDs,
  citation spans/URLs, dates, fiscal period and uncertainty. `no_evidence` and
  `stale_only` never synthesize a replacement source. Query embeddings use the
  official bounded SDK and the same daily/global/owner M2 reservations, with
  cross-request uncertainty blocking and known usage reconciliation.
  Durable requests retain digests/selectors/IDs, not raw questions or query
  vectors. Idempotent completed requests recheck the original selection;
  changed/expired evidence requires a new request, not an implicit paid retry.
- **Dispatch/publication:** `EvidenceSet#dispatch!` rechecks live permissions,
  source credentials, selected fingerprints/current revision, expiry and space
  just before yielding model context outside database transactions. It locks
  selected passage/revision/document rows and rechecks before invoking the
  local transactional publisher. Revoked/expired/changed evidence prevents
  publication; already-transmitted data cannot be recalled. The model block
  and local-only publisher are used by the M4 native loop below. M3 itself
  supplies no inference adapter, conversation store or streaming UI.

Example with an already ingested, owned original-fixture space:

```ruby
result = Research::Retriever.new(
  user: current_user, space: space, request_key: SecureRandom.uuid,
  query: "How did revenue change?", listing_identity: "SYNTH:ALPHA",
  mode: "latest_earnings" # Keyword baseline; add strategy: "hybrid" explicitly to evaluate it.
).call

if result.status == "ready"
  context = result.context_json # Revalidates; no provider call.
else
  [result.status, result.reason] # Explicit no-evidence/stale-only outcome.
end
```

For exact questions pass `fiscal_year: 2026, fiscal_period: "Q3"`. Historical
questions additionally use `mode: "as_of", as_of: "2026-11-01T00:00:00Z"`.
Synthetic vectors are demonstrative hashes, not semantic financial research.
No real provider/paid request, permission enablement or M0/M9 end-to-end
quality/budget/latency acceptance follows from this implementation.

Local validation (2026-11-07): **301 tests / 3,547 assertions**, plus knowledge
**28 / 266**, passed. Production image/assets, running-image eager loading,
healthy web/worker/scheduler/sign-in and a real Sidekiq v1/v2 original-fixture
latest/as-of/hybrid-receipt/guarded-publication smoke passed. The fixture made
zero external calls/spend and was removed completely. Pre/post-schema isolated
restore preserved public rows/indexes/ledger triggers and populated vectors
without changing the source PostgreSQL volume. Adversarial tests and EXPLAIN
show the exact eligible baseline is not truncated by the trial HNSW index.

## M4 model and MCP adapter foundation

The backend now uses the existing official **openai 0.120.0** SDK and pinned
**mcp 1.9.0**, **faraday 2.15.1**, and **event_stream_parser 1.0.0**, compatible
with the unchanged Ruby 3.3/Rails 7.1 application. OpenAI Responses requests use
`gpt-5.4-mini-2026-03-17`, low reasoning, `store: false`, encrypted reasoning
continuation, no background execution, parallel tool execution or automatic
retry/failover. Usage includes billable reasoning output; cached-input discounts
are not assumed. Final typed SDK responses are recursively serialized through
the SDK's JSON API, not its shallow `to_h`.

Equibles MCP uses only `https://mcp.equibles.com/mcp`, encrypted owner credentials
in the Authorization header, an explicit 2025-11-25 handshake and negotiated
session headers. No query-string authentication, OAuth/browser flow, stdio,
sampling, roots, elicitation, autonomous URLs or write tools are exposed.
JSON and SSE decoding, session lifecycle and cancellation belong to the MCP SDK.
The small Faraday adapter delegates sockets to the existing OpenAI SDK's
deadline-aware Net::HTTP implementation: it recalibrates socket timeouts across
headers/body chunks without introducing asynchronous Ruby timeout exceptions.
The fixed-endpoint guard runs before requests; responses have a 256-KiB total
cap, requests a five-second remaining-time cap, and resumption GETs are denied.
The pinned SDK's internal fused-enumerator close helper releases aborted bodies.
No HTTP transport or SSE parser is reimplemented.

Discovery is bounded to two pages of at most 200 tools each. Only
`GetEarningsCallEvent`, `GetEarningsBrief`, and `GetEarningsCallTranscript` are
reviewed. Server descriptions never become system instructions. Flat server
schemas are checked, remote references rejected, and each call also satisfies a
strict application schema fixing ticker/year/quarter, brief limit 1 and transcript
limit 50/offset 0 or 50. Changed schemas, expired sessions, unsupported content
and provider errors abort rather than silently retry. Rendered financial identity,
date and transcript-range headers are validated against the documented format;
date-only UTC sessions remain dates, with publication/knowability explicitly
unknown. Format or identity changes fail closed instead of inventing metadata.

Owner-bound run/model receipts contain digests, selectors, pinned model/prompt,
usage, budgets and error codes, not raw questions, prompts, tool results or
answers. PostgreSQL ownership and immutable run/credential/association guards
protect audit identity. Inference and embedding reservations share the existing
owner/application UTC spend ceilings and global lock; all callers acquire owner
then global locks consistently. Known usage is reconciled; dispatched/uncertain
model usage blocks further owner calls pending review. M5 adds owned conversations
and durable workers below; browser/reconnect control, physical deletion and live
production acceptance remain separate. Live authorization remains default off.

Sources: [official OpenAI Ruby SDK](https://github.com/openai/openai-ruby),
[MCP Ruby transports](https://ruby.sdk.modelcontextprotocol.io/client/transports/),
[MCP cancellation](https://ruby.sdk.modelcontextprotocol.io/client/cancellation/),
[Equibles MCP](https://equibles.com/mcp), and
[earnings tool contracts](https://equibles.com/docs/mcp/tools/earnings).

## M4 application-owned native loop

`Research::Agent::Runtime` is a synchronous server-side service, not a browser
chat endpoint or background agent job. The safe default runs original fixtures
without OpenAI, Equibles or embedding requests:

```ruby
result = Research::Agent::Runtime.new(
  user: owner, request_key: SecureRandom.uuid,
  query: "Summarize original fictional Alpha earnings.",
  listing_identity: "SYNTH:ALPHA", fiscal_year: 2026, fiscal_quarter: 3
).call
```

The result has `run_id`, `status`, `text`, attributed `sources` and per-step
`usage`. The owner-bound receipt retains audit metadata, not the raw answer.
Modes must be explicit: `fixture`, `retained` (M3 `evidence:` only, no MCP
discovery), `live_mcp` (no implicit retained passages), or `mixed` (both).
Retained/mixed require an owned M3 EvidenceSet matching the exact listing,
period and mode. `query_mode: "as_of"` requires retained evidence and its
confirmed cutoff. `latest_earnings` requires guarded M3 authoritative event
metadata even if local passages are absent; MCP event identity must match it.
Missing/stale-only retained evidence returns `no_evidence`/`stale_only` without
calling a model. Live MCP publication/knowability is unknown, not as-of proof.

Each step checks approval, credentials, cancellation, deadline and selected
evidence; validates allowlisted calls; reserves usage before network work;
normalizes evidence; then continues. Repeated name/arguments reuse evidence,
not another request. Tool text/descriptions/documents are untrusted data, not
authority to change instructions, tools, scope or budgets. Sources keep
`retained`/`live_mcp`/`fixture` origins and synthetic markers; injected SDK clients
are test fixtures, not evidence of live provider acceptance.

Admission is one active run/owner, two application-wide. Limits are four model
steps, six data calls including linked latest-event requests, 90 seconds,
10,000 reserved input tokens/step, 12,000 cumulative input and 4096 cumulative
output including reasoning. No tools execute after the fourth step. Source
context is at most six sources, 6000 JSON tokens and 64 KiB; serialized model
history/tools must remain within 9000 tokens before a 1000-token framing
allowance. Token reservations are conservative estimates, not a guarantee of
provider billing. Spend is shared with embeddings: $0.05/run, $0.50/owner UTC
day and $1/application UTC day. MCP control/data exchanges share the existing
quote quota, with at most 16 exchanges/run and the verified allocation capped
at 30/owner/day. Unknown dispatched model usage blocks new paid reservations;
request keys cannot silently replay or switch providers.

Validated answer text must contain an available source ID; this is **citation
presence, not complete claim-entailment or financial-correctness verification**.
M9 quality acceptance remains required. Final local publication rechecks and
locks selected retained evidence, owner/run and credentials. Revocation,
correction, expiry or stale live observations prevent publication; known usage
still settles. Already-transmitted evidence cannot be recalled.

`events:` accepts an internal callback with version 1, run ID, sequence,
UTC time, lifecycle/tool progress, safe errors and text deltas. Financial text
deltas are buffered until full-output validation and guarded publication; tool
progress contains no raw results or credentials. Expected local persistence/
delivery errors surface explicitly; delivery failure after committed publication
does not relabel the run unpublished. These are **not AG-UI events**, authenticated
browser streaming or reconnect guarantees. Keep publishers local-only and
transactional; caller-supplied adapters are trusted application/test code.

Private research additionally requires `agent_enabled`, `derived_answers`,
the pinned `inference_models`, and all existing verified research permissions.
MCP modes also require `mcp_enabled` and an explicit reviewed `mcp_tools` subset.
Populated environment keys alone authorize nothing. M5 below adds conversation/
follow-up budgets and durable worker recovery. Workflow controls, owner-
authenticated cross-process chat/reconnect, disposal and live/quality acceptance
remain M6-M9. No real model/MCP account call or private approval was performed.

## M5 durable research lifecycle

The durable backend wraps M4 without adding a browser chat page. Submit an owned
original-fixture run with `Research::Agent::Lifecycle.submit!`, supplying the
same query/request key/listing/fiscal selectors as M4. It returns a queued
`ResearchAgentRun` with an owned conversation, encrypted user message, immutable
workflow/prompt/pricing versions and lowering-only `preferences` (string keys).
Pass the conversation on follow-ups; the scope cannot change, at most four
submissions are allowed, and preferences cannot raise its original limits.
Owner-scoped reads use `Lifecycle.messages!(user:, conversation_id:)`.

`ResearchAgentJob` receives only the run ID on the dedicated `research` queue.
The separate `research_worker` has two threads; the maintenance worker does not
consume research jobs. PostgreSQL admission still enforces one active run/owner
and two application-wide, including synchronous M4 runs. Atomic claims establish
a random 20-second lease, renewed at guarded checkpoints without extending the
original submission-to-completion deadline. Duplicate deliveries cannot claim a
running or terminal run. Only pre-claim capacity contention may requeue at
15-second intervals, at most four total enqueue attempts and never beyond the
deadline. Provider/model/MCP requests have no automatic charged retry.

Chat has separate retention: original fixtures expire after 24 hours; private
research requires explicit `chat_retention_seconds` of 1..86400, bounded by
licensed retention and approval expiry. Financial answers may expire earlier
with selected live evidence. Bodies are encrypted and filtered from model
inspection/logs; messages do not duplicate raw tool results. Read guards recheck
current approval/credentials, selected retained revisions and expiry. A
display-only evidence restoration never grants another model dispatch or extends
the original retrieval/run deadline. Completed conversation history is bounded
by the same model context caps and rechecked across steps.

Queued paid runs reserve their run ceiling against conversation ($0.20),
owner UTC-day ($0.50) and app UTC-day ($1) spend before queue delivery. Model and
embedding receipts share these holds, not new allowances. Terminal runs release
unused capacity while dispatched/uncertain usage remains reserved for explicit
reconciliation. Pricing is pinned per run; a changed rate card or UTC budget
window stops execution instead of repricing/replaying accepted work.

MCP/REST/quote quota shares one-way owner-key groups and atomic reservations.
Queued live runs hold bounded protocol capacity; other REST and quote calls
cannot consume it. Monotone per-key UTC-day usage survives credential rotation
and connection/owner deletion; owner references are nulled, not provider usage.
Rotation conservatively carries the existing counter onto the new key too until
UTC reset. Key grouping does not establish which distinct keys share a remote
billing account. Quote network reads occur outside database locks, then
recheck credentials/approval before saving; late old responses/errors cannot
overwrite a newer credential's snapshot. Private live agents additionally
require reviewed `quota_daily_capacity` (<=30), `external_usage_reserved_requests`
and `quota_reviewed_until` (future, <=24 hours). Missing/stale/unprepared key
groups are `source_budget_unknown`, not an assumed unused account.
`rails research:prepare_quota_keys` computes private one-way groups locally;
it makes no provider call.

Response observations retain only bounded quota metadata, not arbitrary
headers/credentials. `x-ratelimit-remaining`/`ratelimit-remaining` constrain
capacity only with explicitly reviewed
`quota_header_semantics: utc_daily_requests_remaining`; this does **not** claim
Equibles currently supplies those headers or that their units are verified.
Unknown units stop the live agent. Observations never raise an allowance;
429 blocks the UTC window and numeric Retry-After is diagnostic only. Remote
usage beyond the reviewed allocation is unobservable: local caps are not
guaranteed provider billing/account limits.

`Lifecycle.stop!(user:, run_id:)` cancels queued work or records a stop flag
checked during model streaming, MCP body reads and between steps. Unsafe partial
financial text is not published: incomplete answers retain metadata/known usage
or conservative uncertain reservations, not unvalidated text. Accepted work may
still be billed; cancellation is not a refund.

Expired queues fail explicitly; expired leases become `interrupted`, never an
automatic whole-run replay. Recovery runs on research-worker startup, before
claims, and every maintenance scheduler tick (300 seconds); operators can run
`rails research:recover`. It also nulls expired chat bodies while retaining
audit/usage rows. This is not physical erasure from backups or provider logs;
M8 remains necessary. Redis enqueue ambiguity leaves a durable queued record and
safe request-key lookup, with explicit queue failure rather than a success
fallback. M0 private permissions/account gates remain default off; M6-M9
workflow/UI/reconnect/disposal/live and quality acceptance remain separate.

Local M5 verification: 346 Rails tests/4,007 assertions and 31 knowledge
tests/406 assertions passed. Development/production builds, eager loading,
healthy isolated research/maintenance workers, actual queued original-fixture
completion (encrypted messages/receipts, zero external calls or cost), and full
schema/data/index/trigger/populated-vector restore passed without replacing
the original database volume.

## M6 authenticated research chat

Set the operator flag `RESEARCH_CHAT_ENABLED=1` to expose `/research_chats`;
it defaults to `0`, including Compose. This first UI is explicitly **original
fixture research only**: `SYNTH:ALPHA`, FY2026/Q3, zero external requests/cost.
It does not enable private evidence, OpenAI inference or live MCP access, and
never substitutes fixtures for a failed live request. Existing ERB/shadcn/Tailwind,
Turbo and Stimulus are retained; no React or dashboard rewrite.

Ordinary authenticated forms submit and stop runs without JavaScript. Owner
request keys deduplicate submissions; reloads, snapshots and reconnects are
read-only. Canonical encrypted messages, guarded source metadata and run/usage
receipts are independent of delivery. The page shows saved answers, tool
progress, UTC timing, uncertainty, token/cost reservations and explicit
partial/error states. The complete answer remains withheld until M4's
whole-output checks pass; this is not unvalidated token-by-token financial text.

Cable independently authenticates Warden's Rails session plus a server-side
chat lease. The random token stays in the encrypted Rails session, never HTML,
JavaScript or subscription URLs; only its SHA-256 digest is stored. The lease
expires after 30 minutes, is bound to the password digest, and is revoked and
remotely disconnected on logout. Owner subscription checks and five-second
access rechecks reject expired/cross-owner access. Snapshot polling cannot renew
an expired lease. An authenticated page visit or explicit submission may issue
a fresh chat lease; this is not global Devise idle timeout.
Same-origin WebSocket protection remains enabled.

Development/production Cable use pinned Redis with separate environment
prefixes. Web and the dedicated research worker share Compose's Redis URL.
Worker refresh invalidations are batched (0.3 seconds; terminal events immediate)
and contain no question/answer/evidence text. Redis remote-disconnect failure
cannot prevent ordinary logout: the persisted lease is revoked first, and
periodic access checks still close it. The client debounces authorized
Turbo snapshots and checks every five seconds for missed events. Connected chats
with only finished runs send a version header. After access and evidence checks,
unchanged versions return 204 without rendering or replacing the frame. Active
runs and disconnected clients still poll for full snapshots. Disconnection
clears displayed messages; denied access stops polling and prevents a late
snapshot from restoring protected text. Redis delivery failure is logged;
canonical publication survives. Page responses are `no-store` and opt out of
Turbo caching. The composer stays outside refreshed state, and reconnect never
submits its draft.

Final Markdown uses pinned Kramdown plus an attribute-free Rails HTML allowlist.
Model-authored links/images/scripts are not navigable; source links permit only
exact HTTPS `equibles.com`, port 443, without credentials/query/fragment.
Questions and partial/error text are escaped. Semantic labels/live regions,
keyboard controls and existing themes are retained; no chat motion is required.

**M6-01 through M6-05 are locally verified; M6-06 is partial.** Browser fixture
completion crossed the real Redis/web/research-worker boundary. Reload/offline
recovery preserved two saved messages and one run without resubmitting a draft.
Ownership, session/logout/expiry, no-JavaScript forms, redaction and rendering
have automated tests. Native route coverage is now 20 cases; URL policy has four
Swift tests. Two isolated iOS signed-in chat attempts stopped at the
research-navigation selector, not a passing chat/session test. Android still
lacks Java/SDK tooling. Native keyboard, chat navigation, background/resume,
disconnect/reconnect and logout acceptance remain open; sharing a WebView
proves neither device acceptance nor a Swift/Kotlin-native chatbot. See
[native smoke evidence](../native/smoke/disposable-rails.md).

Final local M6 verification (2026-11-07): **360 Rails tests / 4,191 assertions**
and **32 knowledge tests / 508 assertions**, with no failures or skips.
Development/production builds, eager loading and all Compose service health
checks passed. Browser logout/back navigation removed protected messages;
expiry stopped refresh and rejected a simulated late snapshot. Two disposable
accounts and their completed fixture records were removed. Isolated full-schema
row/index/trigger/rollback and populated-vector dump/restore passed, preserving
the original database volume; private backups remain protected and ignored.
This does not close native M6-06 or enable paid/private research.

## M7 grounded earnings workflow

New fixture chats select the operator-owned `latest_earnings_v1` workflow,
with immutable `research-tools-v1/earnings-quotes-v1` prompt provenance.
Existing backend/legacy conversations retain their workflow. The native Rails
composer exposes approved workflow selection and lowering-only output/tool/time
caps; followups cannot raise the conversation ceiling or silently switch an
explicit listing/fiscal period.

The workflow resolves the exact authoritative latest event before selecting
its transcript/brief evidence. Each turn retrieves and rechecks evidence anew.
Output is deliberately **extractive**, not unverified financial paraphrasing:
strict JSON selects bounded verbatim quotations from supplied source IDs for
summary/results/outlook/risks. Event, listing and period must match. Transcript
forecast excerpts require a management label and cannot be labelled reported
results; briefs are provider interpretation, not independently verified facts.
Selection is labelled model synthesis; quotation support does not prove
real-world truth or general semantic correctness. Unknown publication history,
partial coverage and absent guidance/risks remain explicit.

Conflicts or insufficient material require empty-claim abstention, saved as
incomplete/no-evidence rather than a financial answer. Malformed/unsupported
claims fail explicitly before text publication while retaining settled known
usage. Source text and tools cannot change operator prompts, permissions or
limits. Native chat acceptance and separately authorized live-model quality
evaluation remain open; paid/private inference is still disabled.

## M8 expiry, dependency invalidation and restore quarantine

Research maintenance is separate from quote-snapshot approval. Every 300 seconds
the scheduler enqueues an argument-free `ResearchDisposalJob` on maintenance;
failed enqueue cannot refresh its heartbeat. `bundle exec rails research:dispose`
runs the same idempotent sweep. Database owner locks fence ingestion, retrieval
and publication; no network work is performed under disposal locks.

Read-time owner/permission/revision/expiry guards remain authoritative before
cleanup. Source-derived **questions and answers** recheck the owned retrieval
dependency, including legacy metadata without passage IDs; untracked local
sources fail closed. Retrieval selections and bounded canonical source IDs
link sources to derived messages. Deletion clears selections, redacts both
halves of affected runs, cancels active work, deletes embeddings before passages
and revisions, and clears restrictive current-revision references. Document
tombstones/generations and retained ingestion fingerprints fence late jobs and
re-fetch of deleted material. Existing superseded-purge paths use this same
dependency-aware deletion. Permitted historical versions and stale-but-useful
filings are not deleted merely for age/relevance.

Connection removal purges private corpus/chat bodies but not independent
fixtures. Explicit owner deletion is available through `research:purge_owner`
with `RESEARCH_OWNER_ID` and `CONFIRM_PURGE_RESEARCH=YES`. Tombstones/audit
receipts remain; this is not complete account/ledger erasure. Undispatched
reservations release; accepted unknown usage remains uncertain, never refunded.
Malformed policy/infrastructure uncertainty raises rather than silently
destroying corpus. Sweeps log counts and maximum _known_ deadline-to-cleanup
lag; withdrawals without a recorded deadline are counted as unknown. The
300-second interval plus queue delay is not a verified maximum cleanup SLA.

Before restoring a database, isolate it and set `RESEARCH_RESTORE_PENDING=1`
on **all** web/worker/scheduler processes. Application pages return 503,
Cable rejects access and research dispatch is denied. Run
`bundle exec rails research:restore_review`: copied active runs/ingestions/query
work are interrupted without replay; disallowed corpus and copied chat bodies
are purged while permitted historical corpus can remain. The gate stays on.
Review backup rights, restored quota/billing uncertainty and purge output before
restarting with `0`; do not reuse saved jobs as authorization to pay again.
Malformed gate values fail closed. Process liveness is not restore clearance.

Pure original-fixture backups have the M0 ceiling of seven days. Private research
additionally requires explicit `backup_retention_seconds` (1..604800, no longer
than source retention), `backup_controls_verified=true` and existing backup
rights approval in the separate research policy. These are operator attestations,
not automatic proof of encrypted snapshots, offsite retention or provider erasure.
The local rehearsal's protected full-database dumps contain application data:
they are **not** classified as pure-fixture backups, encrypted/PITR/offsite backup
acceptance or automatic disposal. Their retention remains an operator-review
gate; do not delete unrelated backup files based on research-only approval.
Logical deletion and removal from SQL/vector/full-text search are verified
locally. Vacuum/storage reclamation, WAL/snapshot erasure and external-provider
deletion are different and remain unverified. Accepted external data cannot be
recalled; no zero-data-retention claim or remote deletion implementation follows.
Paid/private use remains disabled.

## M9 offline acceptance and gated rollout

`RAILS_ENV=test bundle exec rails research:evaluate` runs
`original-earnings-acceptance-v1` only in the test database, outside an open
transaction. It creates and removes 24 original documents (four fictional
companies × three fiscal periods × transcript/brief), 120 passages and two
owners. Forty fixed questions comprise 20 supported, ten missing/out-of-scope
and ten temporal/adversarial cases. Separate tests cover corrections,
revocation, disposal/embedding races, malformed streams, injection, accounting,
interruption and cancellation. No live credentials, copied transcripts,
provider calls or charges are required.
Development execution and open transactions are explicitly rejected without
creating corpus. Disabling both retrieval channels raises rather than returning
success-shaped empty evidence.

The evaluator injects a **test-only** original-company permission scope through
the existing policy factory; production fixtures remain restricted to
`SYNTH:ALPHA`, FY2026/Q3. Independent golden owner/period/type/availability IDs
check ranked results, rather than treating the retrieval filter itself as truth.
The corpus fingerprint includes scope, ownership class, source type, availability,
expiry and content:
`45a287e768c35d8a02fbb7cc53337e67a7309ba6d0dc03b76a027f8c8ab3b652`.

Measured locally on 2026-11-07 with Ruby 3.3.0, Rails 7.1.3.4, PostgreSQL 16.15,
pgvector 0.8.1, OpenAI Ruby 0.120.0 and MCP Ruby 1.9.0:

| Baseline | Recall@5 (20 supported) | Retrieval p95 | Extractive fixture support | Unsupported-number probes rejected |
| -------- | ----------------------- | ------------- | -------------------------- | ---------------------------------- |
| Keyword  | 90% (18/20)             | 53.908 ms     | 100%                       | 18/18                              |
| Vector   | 0%                      | 41.805 ms     | Not measurable: no claims  | 0 attempted                        |
| Hybrid   | 90% (18/20)             | 48.676 ms     | 100%                       | 18/18                              |

All three returned zero evidence for the 20 negative cases and zero golden
ownership/temporal/scope leaks. SHA256 fixture embeddings are deliberately not a
semantic model; vector failure and two synonym misses are reported, not hidden
with unrelated evidence. Hybrid gain is zero, below the five-point adoption
threshold: keyword and exact eligible vector search remain the defaults, with
no persistent approximate index.

A temporary actual HNSW plan with `ef_search=40` recovered only **44%** of exact
filtered candidates with iterative scanning off. The same plan with
`hnsw.iterative_scan=strict_order` recovered **100%**, without eligibility leaks.
This candidate-only experiment has no relevance cutoff and is not ANN rollout
approval. It demonstrates why unfiltered nearest neighbours plus post-filtering
can lose valid evidence. Both configurations and the index-use proof are recorded;
the index is removed even on evaluation failure.

Twenty independently persisted original-fixture earnings workflows measured
314.577 ms first/cold execution, 188.923 ms warm p95 and 188.923 ms overall p95,
below the 2-second offline contract. Known zero-cost usage is settled; workflow
records and evaluation owners are cleaned afterward. These are in-process fixture
measurements, not remote inference, queue-inclusive p95 or human-reviewed financial
entailment. Extractive support does not establish real-world accuracy.

The actual rebuilt Compose web/dedicated research worker completed a zero-cost
fixture with three model steps, two tools, two saved messages and lowering-only
1500-output-token/three-tool/60-second controls. Authenticated Redis/Cable
connection and canonical Turbo recovery were checked with **simulated foreground
visibility** in the embedded browser; an unsent draft was preserved and no second
run appeared. Background visibility intentionally suppresses snapshot refresh.
This is not physical-screen or iOS/Android acceptance.

Final Rails regression: **382 tests / 4,401 assertions**, plus **35 curated
knowledge tests / 539 assertions** and successful eager loading.
Development/production asset builds, existing Rails regressions, 20 native route
cases, four Swift URL-policy tests and isolated complete-fingerprint database
restore/SQL rollback passed. Feature disablement returns authenticated 404 without
deleting saved research records; reenablement uses the same database volume.
Disable chat first for rollback; never drop relational tables or use
`DROP EXTENSION ... CASCADE`. Restored traffic remains subject to M8 quarantine.

**Not production-ready:** M9-08 paid/live checks require separately recorded
rights, account/model and budgets; at least 20 authorized live runs and human
claim review remain unperformed. M6-06 physical iOS/Android session, keyboard and
background acceptance, operational encrypted/PITR/offsite backup retention,
provider erasure and production-load acceptance remain open. Defaults still
disable chat and private/paid inference; an explicitly enabled fixture page grants
none of those permissions and no trading capability.

## Rails-native conversational research assessment

This design note records alternatives considered during planning. The milestone
sections above describe the implementation and outstanding approvals.

Architectural direction, assessed 2026-11-07; **the M4 backend is implemented
locally; M5 adds durable state and M6 adds a fixture-only chat UI, not the complete
live research workflow**. Keep the
existing ERB/Turbo/Stimulus and shadcn/Tailwind surfaces. Build a small,
application-owned research orchestrator rather than a general-purpose agent
framework. Borrow CopilotKit's separation of UI, runtime and agent, not its code
or a mandatory frontend/runtime dependency.

Proposed flow:

```text
Authenticated Rails research page
  -> persist message/run and enqueue Active Job
  -> Sidekiq: application-owned agent loop
  -> OpenAI or Anthropic Claude adapter
  -> validate requested tool and reserve quota
  -> owner-scoped Equibles MCP client
  -> evidence and tool result back to model
  -> persisted answer + batched Turbo/Action Cable updates
```

GPT is an OpenAI model family; Claude is Anthropic's. Neither model supplies our
authorization, workflow policies or budgets. Official Ruby SDKs document both
providers; their current minimum Ruby versions admit this checkout's Ruby
version, but exact releases and dependency compatibility still require a locked
installation/test. Start with one provider, keep a narrow adapter for the other,
and do not silently switch providers because that changes data egress and spend.
The official MCP Ruby SDK documents Streamable HTTP clients; HTTP/SSE parser
dependencies, release compatibility and Equibles authentication remain to be
tested. Do not implement MCP framing or model HTTP streaming from scratch.

### Existing foundation and concrete gaps

- Devise authenticates ordinary controller requests; M5 owner-scopes durable
  conversations/messages/runs/usage, and M6 independently authenticates Cable.
- Sidekiq research concurrency is isolated from maintenance. Jobs carry IDs,
  not credentials or raw transcripts.
- Cable now uses authenticated owner subscriptions and shared Redis in
  development/production. Controller authentication alone is insufficient.
- M6 reloads guarded canonical state on batched invalidations and polling;
  broadcasts alone are not durable delivery. Final Markdown and source links
  have separate restrictive policies.
- Existing encrypted owner credentials, explicit entitlement checks and bounded
  Equibles requests are useful patterns. The current snapshot is one USD quote,
  not a research corpus. Research retention, transcripts and model egress need
  their own reviewed scope; do not extend quote approval flags by implication.
- The synthetic research-policy lab demonstrates fixtures only. It is not a
  production prompt-injection detector, budget ledger or model evaluation suite.
- Hotwire Native shells load Rails HTML with their own cookie sessions. The
  same chat page is plausible without React/React Native, but streaming,
  background/resume, keyboard, cancellation and logout need real-device checks.

### Native workflow and policy layer

Keep the first workflow narrow: latest earnings summary with follow-ups. Resolve
the latest call event before selecting its brief; use the exact-period transcript
when the newest approved brief is older. Record what was actually consulted and
link evidence. Unknown or missing material must be visible, not invented.

Store versioned workflow/prompt definitions, permitted tools and provider/model
configuration. Users may lower their limits; they must not raise operator caps.
Enforce limits outside the model: per-run input/output bounds, tool calls,
steps, elapsed time, concurrent runs, and daily owner/application spend.
Atomically reserve conservative capacity before each external call, settle
against reported usage, and retain uncertain reservations for reconciliation
after timeouts. Billing can exceed observed partial usage on cancellation or
ambiguous failures; local enforcement is not a guaranteed provider billing cap.
Equibles quota is also shared with REST/MCP clients outside this app, so check
provider rate limits and do not treat our local ledger as the global counter.

Use explicit queued/running/completed/failed/cancelled/interrupted states,
request deduplication and guarded state transitions. Check cancellation between
steps and during provider streaming where supported; do not promise refund of
work already accepted. Avoid replaying an entire charged run automatically after
a worker failure. Do not hold database locks throughout model/network calls.

Expose only reviewed research tools and validated arguments, even if MCP
discovery returns additional tools. Do not expose portfolio mutations, broker
credentials, arbitrary URLs, shell execution or trading tools. Treat retrieved
content as untrusted evidence. Validate citations against retrieved evidence IDs;
valid IDs alone do not prove that the generated claim is supported.

Test workflows with deterministic fake model/tool adapters by default: stale
brief fallback, missing transcript, unsupported citations, malicious tool
instructions, cross-owner access, quota races, duplicate jobs, cancellation,
disconnect/reconnect and worker interruption. Live evaluations should be
explicitly authorized, budgeted and scored for factual/citation support,
recency, latency and measured usage cost. They must not be mandatory CI calls.

AG-UI is optional interoperability, not a prerequisite for our own Hotwire UI.
MCP remains the external tool protocol. An internal, versioned event vocabulary
can represent run progress, text deltas, tool status and errors without claiming
AG-UI compatibility. Model API streams, MCP transport and browser streaming are
three separate connections.

Sources: [CopilotKit architecture](https://docs.copilotkit.ai/concepts/architecture),
[OpenAI Ruby SDK](https://github.com/openai/openai-ruby),
[Anthropic Ruby SDK](https://github.com/anthropics/anthropic-sdk-ruby),
[MCP Ruby client transports](https://ruby.sdk.modelcontextprotocol.io/client/transports/),
and [Rails 7.1 Action Cable](https://guides.rubyonrails.org/v7.1/action_cable_overview.html).
