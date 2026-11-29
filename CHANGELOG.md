# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## 0.2.1 (2026-11-29)

- Container image for Orchard hosting: a `Dockerfile` + `docker-entrypoint.sh` serving HTTP on
  `$PORT` (default) or stdio, published by `.github/workflows/docker-publish.yml` as
  `ghcr.io/query-farm/vgi-google-analytics:X.Y.Z` on each `vX.Y.Z` tag (`:edge` from `main`).
- `ci/check-version.sh` asserts a release tag matches `__version__`.

## 0.2.0 (2026-11-25)

- Speaks VGI protocol 3.4: require vgi-python `>=0.55.1,<0.56`; uv.lock re-locked. This release
  needs Haybarn 2.0.1 (or stock DuckDB 2.0 with `INSTALL vgi FROM query_farm`): Haybarn 2.0.0
  loads a 3.3 `vgi` extension that cannot attach it.
- SQL tests run on haybarn-unittest 2.0.1rc3.
- `serve` extra is `vgi-python[http,oauth]` (HTTP serving plus the JWT verification Orchard
  hosted mode needs).

## 0.1.3 (2026-11-16)

- Python 3.14 is now the floor (CI, Docker image, tooling).
- Offline SQL tests (`test/sql/*.test`) against a mock Google Analytics API,
  run through DuckDB over stdio, launch and HTTP by `ci/run-integration.sh`
  (`make test-sql-all`), and in CI.

## 0.1.2 (2026-11-16)

- Bump vgi-python to 0.52.2.

## 0.1.1 - 2026-11-14

### Changed

- Docs link to upstream: the catalog documentation now links the GA4 Data API,
  its dimensions-and-metrics schema and quotas, the Admin API, and Application
  Default Credentials (vgi-lint VGI183).

## 0.1.0 - 2026-11-14

First release: read-only Google Analytics 4 for DuckDB.

### Added

- **Reports.** `report()` runs the GA4 Data API's `runReport` with typed
  columns derived from the property's metadata at bind time (`BIGINT` / `DOUBLE`
  metrics; `DATE` / `TIMESTAMP` calendar dimensions), date-range comparison
  (`dateRange` column), JSON dimension and metric filters, `keep_empty_rows`,
  `currency_code`, `max_rows`, optional data-quality columns and an opt-in
  `cache_ttl`. Rows stream one offset page per tick.
- **Realtime.** `realtime_report()` over the last 30 (or 60) minutes.
- **Discovery.** `dimensions()`, `metrics()`, `check_compatibility()` and
  `property_quota()`.
- **Configuration.** Tables `account_summaries`, `accounts`, `properties`;
  functions `data_streams()`, `custom_dimensions()`, `custom_metrics()` and
  `key_events()`, each accepting `''` to walk every readable property.
- **Credentials.** A `google_analytics` DuckDB secret type taking a
  service-account key, an OAuth refresh-token grant or an access token, with
  Application Default Credentials as a stdio-only fallback.
- **ATTACH options.** `credentials` (`auto` / `secret`), `report_page_size`,
  `data_api_url` and `admin_api_url`, validated at ATTACH. The worker reads no
  environment variables of its own; the HTTP server's ADC fallback is an
  operator-only `--allow-adc` flag.
- **Filter pushdown.** String `=` / `IN` predicates on report dimensions are
  sent to GA4; every pushed predicate is also applied by the worker.
- **Read-only guarantees.** One HTTP chokepoint with a GET + three-read-RPC
  allow-list, the `analytics.readonly` scope only, and numeric-only ids in URL
  paths, all held by `tests/test_readonly_guard.py`.
- **Tests and CI.** Unit tests, an offline SQL end-to-end tier against a fake
  GA4 server, a live tier, ruff, mypy `--strict` and vgi-lint (100/100).
- **Browser sign-in.** `ATTACH ... (credentials 'oauth')` signs in through
  Query Farm's shared Desktop OAuth app, with PKCE and a temporary loopback
  callback. Each attachment gets its own login; its refreshable grant travels
  in the client's opaque attach data, so any worker — including a replacement
  after the signing-in worker exits, or with `POOL false` — can refresh it.
  No credential files, OS keychain or token server. Query Farm supplies the
  app registration in `oauth_app.py`; end users configure nothing.

- **Every property at once for reports.** `report()`, `realtime_report()`,
  `check_compatibility()` and `property_quota()` accept `''` to run on every
  readable property, one property per tick. `WHERE property_id = ...` / `IN`
  visits only the named properties, for these and for the four configuration
  functions.
- **Composed examples.** Catalog examples that combine functions:
  `report()` joined to `properties` (revenue per session with each property's
  currency), `report()` joined to `key_events()` (how often each key event
  fired per property), and `data_streams()` joined to `account_summaries`
  (the account and property behind each web measurement id). The offline
  suite executes each against the fake server.
- **Secret documentation.** Every `google_analytics` secret parameter carries a
  description, and the secret type links to the README's credentials section.

### Changed

- Standardized the Google OAuth runtime, portable grant validation, credential
  selection, and callback pages across Analytics and Search Console. Shared
  files and policy tests have a sync command and a Search Console CI parity
  check against the canonical Analytics source. Client registrations and
  read-only scopes remain connector-specific.
- Both workers reject obsolete `oauth_profile` / `oauth_reauth` options;
  browser sign-in requires explicit `credentials 'oauth'`.
- Browser sign-in responses use a self-contained Query Farm page with light
  and dark themes, connector-specific documentation, and distinct received,
  declined and invalid response states. Authorization receipt is shown before
  the SQL session completes the credential exchange.
- `report()`, `realtime_report()` and `check_compatibility()` gain a leading
  `property_id` column.
- Upgraded to `vgi-python` 0.48.2 and `vgi-rpc` 0.52.4, with canonical VGI 3
  table constraints. Clients now need a VGI 3 extension (Haybarn 2.0.0rc11 or
  newer). Workers use DuckDB 1.5.5 for the SDK's pinned filter-evaluation
  profile; SQL tests launch isolated workers from their PEP-723 headers.
- Updated the SQL test client to Haybarn 2.0.0rc11 and `vgi-lint-check` to 2.0.0.
- Browser sign-in is disabled on every shared transport (`--http`, `--tcp`,
  `--unix`), and those transports fall back to ADC only with `--allow-adc`,
  whichever entry point started them.
- OAuth mode rejects `data_api_url` / `admin_api_url` overrides, so a Google
  token is only ever sent to Google.

### Fixed

- Catalog examples, executable examples and agent graders passed the property
  as a scalar subquery, which DuckDB rejects as a table-function argument, so
  none of them ran. They now use `''`, and the offline suite executes every one
  against the fake.
