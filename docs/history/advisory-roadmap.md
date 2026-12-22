# Archived advisory roadmap

This superseded proposal describes neither the [current application](../../README.md)
nor an approved launch plan. It is retained only as a record of earlier decisions.

## Historical US Equities Advisory Product (Superseded)

See [current features](../features.md) for the implemented scope. Alpaca,
personalized recommendations, broker orders, push notifications and the proposed
Next.js and React Native clients are not part of the application. This proposal
does not authorize account access, spending, provider data publication or trading.

The intended business is a Wyoming LLC owned and operated by its Pakistan-based owner, serving eligible US-resident customers initially. Pakistani-resident customers are outside the initial target market. Entity formation does not authorize investment advice; actual ownership, operating location, customer states, and activities must be disclosed to prospective regulated partners.

### Initial Scope and Responsibilities

The initial product is **app-generated, non-discretionary investment advice with explicit user-confirmed execution**, not autonomous portfolio management. Algorithms generate recommendations; the customer decides whether to place each order. User confirmation does not remove investment-adviser obligations.

| Component                   | Planned responsibility                                                                                                                                           | Required before launch                                                                                                                            |
| --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| Equibles                    | Licensed research inputs, fundamentals, corporate actions, and eligible historical/current prices.                                                               | Written confirmation of dataset coverage, commercial rights, derived signals, automated/non-display analysis, and notification use.               |
| Advisory business           | Customer investment profile, objectives and risk assessment, recommendation generation, portfolio constraints, explanations, disclosures, and ongoing oversight. | Appropriate adviser registration or a genuine supervised arrangement with a registered investment adviser, determined with US securities counsel. |
| Alpaca                      | Approved brokerage relationship, account opening and agreed KYC/AML functions, funding, custody, execution, confirmations, and statements.                       | Commercial approval of the entity, operating location, advisory model, customer eligibility, and allocation of responsibilities.                  |
| Rails API and workers       | Authorization, research ingestion, versioned strategy calculations, recommendation lifecycle, order controls, audit records, and reconciliation.                 | Tested security, data quality, risk controls, operational monitoring, and failure recovery.                                                       |
| Next.js and React Native    | Web, Android, and iOS recommendation review, user confirmation, and order-status views.                                                                          | Authenticated account access and explicit order authorization.                                                                                    |
| Notification infrastructure | Persisted in-app inbox, Apple Push Notification service (APNs), Firebase Cloud Messaging (FCM), and web push where supported.                                    | Delivery permissions, device-token lifecycle, preferences, deduplication, expiry, and privacy controls.                                           |

Alpaca and Equibles are candidate brokerage and research providers, not a complete robo-advisory service. Neither supplies our advisory authorization, investment strategy, client application, or device-notification infrastructure. An advisory partner must actually oversee the service; its registration cannot simply be borrowed. Any registrations required for our own entity or personnel remain subject to review. See the [SEC's robo-adviser guidance](https://www.sec.gov/news/pressrelease/2017-52.html).

For customers connecting existing accounts, evaluate [Alpaca Connect/OAuth](https://alpaca.markets/oauth) first. Use an approved Broker API arrangement if embedded account opening or the advisory relationship requires it. Confirm the integration model with Alpaca rather than assuming OAuth permission authorizes investment advice. Customers fund their individual brokerage accounts through approved broker-supported rails; the initial product must not collect or pool investment funds in the LLC's operating account.

### Eligible Investments

Start with US-listed stocks and US-listed equity ETFs, subject to explicit instrument approval. The eligible universe is the intersection of our product allowlist, licensed Equibles coverage, and Alpaca's current account-specific trading permissions and instrument availability. A ticker appearing in either provider is not sufficient evidence of eligibility. Restrict initial trading to long-only positions without leverage; inverse, leveraged, crypto-linked, and non-equity ETFs are outside this scope.

Equibles is **not US-only**: its [dataset catalog](https://equibles.com/data) and [price documentation](https://equibles.com/docs/api/endpoints/prices) describe international listings, ETFs/funds, and options research in addition to US stocks. That broader provider coverage does not expand our launch scope. These sources do not establish a dedicated crypto-market-data feed suitable for this product; crypto remains excluded regardless of future provider support. Dataset availability also does not establish tradability or commercial-use rights.

### Recommendation, Notification, and Order Flow

1. Establish the customer advisory relationship, investment profile, consent, and approved brokerage connection before issuing personalized recommendations.
2. Ingest licensed data and record its source, market timestamp, delay, and quality. Generate a versioned recommendation with rationale, risks, proposed action, applicable account, and expiry; suppress recommendations when inputs are missing, stale, or outside the strategy's permitted timing.
3. Persist the recommendation in the authenticated in-app inbox, then enqueue a best-effort device notification. Avoid sensitive holdings, balances, or actionable order instructions on the lock screen; deep-link to the authenticated review screen.
4. On review, check recommendation validity and refresh account state, prices, buying power, existing positions, open orders, and instrument eligibility. Present current order details, estimated impact, risks, and applicable disclosures. A recommendation price is not a guaranteed execution price.
5. Require explicit confirmation of the displayed order. Receiving, opening, or dismissing a notification is never order authorization. Expired or materially changed recommendations require a new review and confirmation; no response means no order.
6. Submit through the approved Alpaca integration with durable duplicate-order prevention. Reconcile timeouts before resubmitting; track acceptance, partial fills, rejection, cancellation, and final execution separately. Keep an auditable record of advice, notification attempts, user authorization, and broker outcomes.

Notifications are near-real-time, best-effort alerts, not guaranteed delivery or execution. Devices can be offline, permissions revoked, or operating systems can delay delivery. The inbox is the durable reference, and a delayed alert must not revive an expired recommendation. Broker order events, rather than notification delivery, determine execution status. This user-review workflow is not suitable for latency-sensitive or high-frequency strategies.

### Commercial Use and Data Timing

Provider information was reviewed on **November 3, 2026**; verify current contracts and documentation before implementation or launch.

- [Equibles pricing](https://equibles.com/pricing) and [price documentation](https://equibles.com/docs/api/endpoints/prices) distinguish Plus's 15-minute delayed US quotes from Pro's real-time US quotes. Intraday snapshots are not a guaranteed streaming feed or historical intraday candle service. Match strategy frequency to measured freshness, request quotas, historical depth, and a contracted delivery mechanism; do not describe delayed or end-of-day inputs as real-time merely because the alert is sent immediately.
- For the updated [Equibles distribution terms](https://equibles.com/legal/terms#pro-distribution-rights), see the [C03 review](../features.md#c01-c03-verification-review-2026-11-07). Explicitly scope derived recommendations, automated/non-display processing, push notifications, historical storage/backtesting, and first-party Rails API delivery to web/mobile clients. Do not assume a derived signal bypasses source restrictions.
- Attribute permitted Equibles data close to its presentation, for example "Data by Equibles" with the required followable link. Do not expose a downstream data API, bulk feed, or export without separate rights. End-user market-data entitlements apply independently to any data obtained from Alpaca.
- Validate corporate-action adjustments, point-in-time inputs, missing history, delistings, strategy risk limits, and realistic costs/slippage before relying on backtests. Agree broker and data-provider outage behavior, monitoring, and a trading kill switch before live use.
- Complete securities counsel review, the required advisory arrangement, Alpaca production approval, data licensing, paper-trading validation, privacy/security review, and operational readiness before distributing live personalized advice or enabling real-money orders. No such approval or agreement is represented by this roadmap.

### Deferred Asset Classes and Capabilities

These are future evaluation areas, not supported portfolios, scheduled releases, or promised provider capabilities. Do not generate advice or enable orders for them in the initial product.

| Future area                                                                      | Deferred work and dependencies                                                                                                                             |
| -------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Non-US equities and international portfolios                                     | Listing/currency identity, licensed coverage, FX, market calendars, broker access, tax, and jurisdiction review.                                           |
| Bonds, Treasuries, fixed-income ETFs, mutual funds, and cash-management products | Product-specific data, valuation/risk models, account permissions, liquidity, and disclosures.                                                             |
| Options, futures, commodities, and foreign exchange                              | New data licenses, strategy validation, derivatives-specific permissions, broker capabilities, and regulatory analysis.                                    |
| Crypto, tokenized assets, and crypto-linked funds                                | Separate custody, market data, execution, licensing, risk, and regulatory work; explicitly excluded for now.                                               |
| Margin, short selling, and leveraged/inverse products                            | Additional suitability, borrowing, exposure controls, account permissions, and risk disclosures.                                                           |
| Autonomous discretionary rebalancing and multi-broker management                 | Separately approved advisory authority, mandates, supervision, allocation/reconciliation, and broker agreements; not enabled by current per-order consent. |
| Retirement/tax-advantaged accounts and non-US customers                          | Account-specific advice and tax obligations, customer eligibility, agreements, and jurisdiction-specific approvals.                                        |
