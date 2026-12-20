# Shared foundations: Fizzy comparison

Fast Retro runs Rails `8.2.0.alpha` at commit
`439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7`, matching both lockfiles in
Fizzy `a56e6f485`. The revision is explicit in Gemfile so subsequent bundling
cannot silently move to another alpha. Like Fizzy, application defaults remain
at `config.load_defaults 8.1`; Ruby stays at 4.0.10 (including the Hotcell image).

Initial batches referenced Fizzy `aef43ac9c` and `4b5c05a84`; the latest sync
targets `a56e6f485` (2026-12-20). The source mapping below describes the final
implementation, including the replacement of the former Rails 8.1 compatibility code.

## Security and browser foundations

Paths below are repository relative. `[fizzy]` means the corresponding source
was read in that checkout; compatibility changes are listed explicitly.

| Fast Retro file | Source and adaptation |
| --- | --- |
| `app/models/trusted_types_violation.rb` | [fizzy] same path, unchanged |
| `app/controllers/trusted_types_reports_controller.rb` | [fizzy] same path, unchanged |
| `lib/rails_ext/action_text_content_attachment_render_by_path.rb` | [fizzy] same path, unchanged |
| `config/initializers/vips.rb` | [fizzy] same path, with the Hotcell branch and adapted `FastRetro::Cell` namespace; SaaS processing runs in the cell |
| `.github/workflows/test.yml` | [fizzy] same path; install the required `libvips` system package before booting Rails on both SaaS and OSS runners. Fast Retro does not need Fizzy's additional MySQL packages. |
| `app/controllers/concerns/request_forgery_protection.rb` | [fizzy] same path, unchanged at `4b5c05a84`; native Rails `using: :header_only` and Fizzy's explicit JSON exception replace the former backport |
| `lib/sentry_sql_redaction.rb` | [fizzy] `saas/lib/fizzy/saas/sentry_sql_redaction.rb`; now includes SQL backstops as well as the local path filter |
| `lib/credential_path_filter.rb` | [kein Vorbild] compatibility implementation for the unavailable private `rails_structured_logging` dependency; follows Fizzy's route declarations and credential-path test cases |
| `lib/rails_ext/action_dispatch_filter_path_parameters.rb` | [fizzy] route DSL from `config/routes.rb`; implements filtering rather than copying the OSS no-op fallback, so request paths, route parameters and logged redirects are actually redacted |
| `test/integration/credential_paths_test.rb` | [fizzy] `saas/test/integration/credential_paths_test.rb` and `structured_log_redaction_test.rb`; actual Rails logs and serialized Sentry events |
| `test/integration/vips_configuration_test.rb` | [fizzy] `config/initializers/vips.rb` contract; verifies limits and real TIFF rejection/PNG processing |
| `test/lib/rails_ext/action_text_content_attachment_render_by_path_test.rb` | [fizzy] same path; retains the rendering regression without the source-reflection test |
| `test/middleware/trusted_types_report_only_test.rb` | [fizzy] same path, unchanged |
| `test/models/trusted_types_violation_test.rb` | [fizzy] same path; retro routes replace card routes |
| `test/controllers/trusted_types_reports_controller_test.rb` | [fizzy] same path; retro fixtures and oversized report case |

Existing files use these additional reference sections:

- [fizzy] `app/controllers/concerns/authentication.rb` and
  `app/models/identity.rb`: logout disconnects the identity's account connections.
- [fizzy] `authentication/via_magic_link.rb`: development-only code display,
  with `MagicLink::Code.generate` for the fake login flow on Rails 8.1.
- [fizzy] `config/environments/production.rb`: `BASE_URL` and selectable local
  storage. Fast Retro's SaaS override keeps S3; its host allowlist follows the
  configured public host.
- [fizzy] `config/initializers/content_security_policy.rb` and
  `saas/config/environments/production.rb`: sampled Trusted Types report-only
  header and local collector. Self-hosting defaults to zero; SaaS uses 1%.

The private logging gem could not be fetched and is not published on RubyGems.
Its internals are therefore not claimed to be byte-identical. The local adapter
covers the credential-bearing routes Fast Retro actually exposes, including
account prefixes and unmatched scanner suffixes. SQL redaction is included in the subsequent five-point batch below.

## Five further changes

| Fast Retro file | Source and adaptation |
| --- | --- |
| `lib/rails_ext/active_record_sql_redaction.rb` | [fizzy] same path, unchanged at `4b5c05a84`; native prepended notification subscriber and error filtering replace the entire Rails 8.1 adapter |
| `lib/sentry_sql_redaction.rb` | [fizzy] `saas/lib/fizzy/saas/sentry_sql_redaction.rb`; removes the SaaS namespace and uses the existing local path filter. Supersedes `sentry_path_redaction.rb`; existing callers migrate to the full module. |
| `lib/rails_ext/active_storage_analyze_job_suppress_broadcasts.rb` | [fizzy] same path; substitutes `Feedback` and `Action` for `Board` and `Card`. The existing direct broadcast callbacks now honor Turbo's `suppressed_turbo_broadcasts?` flag. |
| `config/initializers/active_storage_purge_on_last_attachment.rb` | [fizzy] same path, unchanged. Shared embeds retain their file and avoid redundant purge jobs; the last removal still cleans up. |
| `config/initializers/sanitization.rb` | [fizzy] same path, unchanged. Rich text retains disclosure/table/video markup while its sanitizer still strips executable markup. |
| `config/environments/production.rb` | [fizzy] same path, SSL section copied unchanged: `ASSUME_SSL` and `FORCE_SSL` override the common `DISABLE_SSL` default independently. |
| `test/lib/rails_ext/active_record_sql_redaction_test.rb` | [fizzy] same path; SQLite and Fast Retro fixtures, real query/notification/log/error boundaries, no subscriber-order source assertions. |
| `test/lib/sentry_sql_redaction_test.rb` | [fizzy] `saas/test/integration/structured_log_redaction_test.rb`; configured SDK callbacks and serialized error/transaction/breadcrumb diagnostics, without sending an event. |
| `test/models/active_storage/attachment_purge_test.rb` | [fizzy] `test/models/storage/no_reuse_test.rb`; shared rich-text embeds, explicit/implicit removal, last-file cleanup, orphan cleanup. |
| `test/helpers/rich_text_sanitization_test.rb` | [fizzy] `config/initializers/sanitization.rb` and `test/helpers/rich_text_style_sanitization_test.rb`; checks rendered formatting and executable-markup rejection. |
| Existing Active Storage job and production integration tests | [fizzy] the analysis suppression patch, purge tests, production configuration and SaaS Sentry tests; covers later broadcasts after success/error and production hook wiring. |

The five main regressions were demonstrated before implementation: raw SQL
notification binds/literals/errors, analysis broadcasts, redundant purge jobs,
stripped disclosure markup and ignored individual SSL overrides. The orphan
attachment case also reproduced a `NoMethodError` before the purge patch.

## User authorization and email confirmation

These sources stay pinned to the already reviewed Fizzy `aef43ac9c`.
Fast Retro keeps its browser flows and existing JSON update contract.

| Fast Retro file | Source and adaptation |
| --- | --- |
| `app/controllers/users_controller.rb` | [fizzy] same path; `can_change?` protects updates and lookup selects active account users. Existing admin-only deletion, localized deletion notice and JSON update 204/error responses remain. No JSON profile or deletion API is added. |
| `app/controllers/users/roles_controller.rb` | [fizzy] same path; active account scope and the existing HTML form response. |
| `app/controllers/users/email_addresses_controller.rb` | [fizzy] same path; format/current-address/duplicate-membership validation before mail delivery, retaining browser responses. |
| `test/controllers/users_controller_test.rb` | [fizzy] same path; browser session role/ownership matrix, protected attributes, active/foreign account boundaries, profile and deactivation. Also preserves the pre-existing JSON update contract. |
| `test/controllers/users/roles_controller_test.rb` | [fizzy] same path; web form promotion/demotion, permissions, active/foreign scope and permitted roles. |
| `test/controllers/users/email_addresses_controller_test.rb` | [fizzy] same path; browser invalid/current/duplicate-address cases, cross-account identity, ownership and a real test-mail confirmation round trip. |

## Updated storage and audit behavior

This batch follows the newer Fizzy commit `4b5c05a84`. Rails now matches its 8.2 alpha revision. No OAuth/Connected Apps implementation is introduced.

| Fast Retro file | Source and adaptation |
| --- | --- |
| `lib/rails_ext/active_storage_serve_unknown_types_as_binary.rb` | [fizzy] same path, unchanged at `4b5c05a84`; replaces the earlier MIME deny-list extension. Existing upload type/size validation remains independent. |
| `lib/rails_ext/active_storage_proxy_disabled.rb` | [fizzy] same path, unchanged; both proxy controller routes answer 404 before lookup or processing. Their authorization concerns stay installed. |
| `bin/bundler-audit` | [fizzy] same path, unchanged; shared advisory database operations take the same sibling `.lock` file across checkouts. |
| `test/integration/active_storage_served_content_types_test.rb` | [fizzy] same path; authenticated redirect/disk responses, legacy/internal declarations, binary headers, supported types, malformed/Unicode/control/parameter cases and the Rails binary override. |
| `test/scripts/bundler_audit_test.rb` | [fizzy] `bin/bundler-audit` behavior; starts the real CLI against an isolated advisory path, holds its OS file lock and verifies waiting plus resumption without network access. |

## Intentional API removal

The API additions were removed at the user's request. This deliberately differs
from Fizzy: Fast Retro is a browser application and does not need personal
access tokens, Bearer authentication, global identity discovery or the added
JSON login/profile/role/email-change responses. Their controllers, templates,
model, association, unused HTTP-token backport, migration and dedicated tests
are removed together. The local development token migration was rolled back
before deleting the uncommitted migration; no production database was touched.

The original JSON responses for retros, user updates, WebAuthn challenges,
rich-text uploads and other existing browser features remain. Session cookies,
magic links, passkeys, one-time device transfers, authorization and private
storage protections remain. SQL redaction tests now use magic links and device
transfers instead of API tokens, retaining bind/cache/bulk/error coverage.

| Fast Retro file | Source and adaptation |
| --- | --- |
| `app/controllers/concerns/request_forgery_protection.rb` | [fizzy] same path, unchanged. Header-only verification uses Rails 8.2 directly. Fizzy's JSON exception accepts absent fetch metadata; explicit cross-site or invalid metadata and mismatched origins remain rejected |
| `test/integration/request_forgery_protection_test.rb` | [fizzy] `test/controllers/concerns/request_forgery_protection_test.rb`; retained real request coverage for fetch metadata, origin and HTTP fallback, including Fizzy's JSON exception and rejection of explicit cross-site metadata. |
| `test/integration/web_app_authentication_test.rb` | [kein Vorbild] removal regression contract using the project's integration test structure: removed routes return 404, Authorization headers cannot replace cookies, and JSON login requests follow browser redirects without exposing credentials. |
| `test/controllers/sessions/passkeys_controller_test.rb` | [fizzy] same path; keeps malformed/unsigned-counter/signature checks using browser responses and ensures JSON requests no longer return session credentials. |
| `test/controllers/retros_controller_test.rb` | Fast Retro's existing controller tests; checks that the original JSON create/update/delete lifecycle still works with session cookies. |

The API-removal regression tests first failed against the still-exposed endpoints, Bearer challenges and credential responses. The CSRF contract was subsequently aligned to Fizzy when the user authorized the Rails 8.2 upgrade. Dedicated API tests were
removed because their entire feature is removed; security tests were retained
at their browser or logging boundary instead of being deleted with the API.

Before the Rails upgrade, seventeen temporary mutation probes independently disabled JSON-CSRF, origin,
HTTPS/protocol, user authorization/scope/parameter, email validation/ownership,
SQL table redaction and credential-response protections. Every probe failed on
the intended assertion; all source mutations were restored before final CI.

## Rails 8.2 alignment and remaining limits

The upgrade removes the custom CSRF strategy, SQL notification fanout patch,
mail-delivery payload adapter and old storage log event conversion. The following
files are byte-identical to Fizzy `4b5c05a84`:

- `app/controllers/concerns/request_forgery_protection.rb`
- All 21 Ruby files under `lib/action_pack/`
- `lib/rails_ext/action_mailer_delivered_event_without_mail.rb`
- `lib/rails_ext/action_mailer_mail_delivery_job.rb`
- `lib/rails_ext/action_pack_passkey_infer_name_from_aaguid.rb`
- `lib/rails_ext/action_text_content_attachment_render_by_path.rb`
- `lib/rails_ext/active_record_replica_support.rb`
- `lib/rails_ext/active_record_sql_redaction.rb`
- `lib/rails_ext/active_storage_analyze_job_skip_detached.rb`
- `lib/rails_ext/active_storage_log_subscriber_filtered_urls.rb`
- `lib/rails_ext/active_storage_proxy_disabled.rb`
- `lib/rails_ext/active_storage_serve_unknown_types_as_binary.rb`
- `lib/rails_ext/active_storage_transform_jobs_discard_file_not_found.rb`

Additional source mappings:

| Fast Retro file | Source and adaptation |
| --- | --- |
| `config/application.rb` | [fizzy] same path; enables `Rails.event.debug_mode` with the same after-initialize block. Keeps Fizzy's 8.1 configuration defaults on the 8.2 runtime. |
| `config/initializers/sentry.rb` | [fizzy] `saas/lib/fizzy/saas/engine.rb`, Action Cable visibility compatibility block. Inner code is unchanged; `config.after_initialize` becomes `Rails.application.config.after_initialize` outside the SaaS engine. Preserves Sentry instrumentation while making WebSocket connect/disconnect work on Rails 8.2. |
| `test/test_helper.rb`, `test/test_helpers/session_test_helper.rb` | [fizzy] same paths; assign merged URL options rather than mutating Rails 8.2's frozen defaults, and load routes before constructing an integration session. Fast Retro's account fixtures replace Fizzy's fixtures. |
| `test/integration/active_storage_authorization_test.rb` | Same immutable URL-options pattern; existing private-storage behavior and deactivated-member denial remain. |
| `test/jobs/active_storage_jobs_test.rb` | [fizzy] `test/lib/rails_ext/active_storage_transform_jobs_discard_file_not_found_test.rb`; adds the new `CreateVariantsJob` missing-file discard/report contract, with no retries. |
| `test/lib/rails_ext/active_record_sql_redaction_test.rb`, `test/mailers/magic_link_mailer_test.rb` | [fizzy] SQL/mail redaction tests; observe the actual `Rails.event` payload as well as existing notifications/logs and delivery. |
| `test/integration/sensitive_logging_test.rb` | [fizzy] SQL/mail subscriber-ordering contracts, exercised with the existing isolated-boot test pattern: consumers registered before Rails boot must receive redacted SQL and mail. No subscriber identity or source assertions. |
| `test/controllers/retros/exports_controller_test.rb` | [kein Vorbild] Fast Retro-specific workbook compatibility check: reads the actual XLSX ZIP/XML, verifies both worksheets, published Unicode/text content and exclusion of draft content. |

Rails 8.2 requires Marcel 2; released Caxlsx 4.5.0 only accepts Marcel 1.
The Excel exporter therefore uses the upstream implementation pinned to
[`ef607a93dcedb37f2704e8e549bc59b62f633ea7`](https://github.com/caxlsx/caxlsx/commit/ef607a93dcedb37f2704e8e549bc59b62f633ea7),
whose dependency allows Marcel >= 1 and < 3. No Caxlsx fork or local dependency
patch is introduced. CSV and XLSX behavior remain covered by real downloads.

Exact parity remains impossible for Fizzy's private
`basecamp/rails-structured-logging` dependency: both available GitHub connections
return 404, and the user confirmed no authorized source is available. The existing
`CredentialPathFilter` and route/logging integration remain deliberately, so
credential paths are still scrubbed in both logs and Sentry. These are local
implementations, not copies of inaccessible source.

Fast Retro also retains its own domain models, tenant ownership checks, fixtures,
integer-ID migrations, UI, and the requested API removal. Those differences are
independent of Rails version. This PR does not claim that the entire app is
byte-identical to Fizzy.

Five upgrade-specific counterprobes removed SQL/mail subscriber precedence,
the new variant-job discard handler, Fizzy's JSON exception and the Sentry
WebSocket compatibility block separately. Every probe reproduced its intended
failure, including an actual browser connection failure; all source changes
were restored. The early-consumer test also passes with CI eager loading.

## Verification

Focused tests exercise real browser session cookies, login/logout, passkeys,
device transfers, permission and tenant boundaries, email confirmations,
private file downloads, SQL diagnostics, credential paths and Sentry callbacks.
Production configuration tests boot isolated applications with in-memory
databases. Sentry callback tests send no events, and test mails stay local.

Final Rails 8.2 validation: full `bin/ci` passes for SaaS and OSS, each with
574 application tests / 2,951 assertions and 11 system tests / 45 assertions
(one existing system-test skip per mode). All 22 JavaScript tests, style,
dependency/importmap/npm audits, Brakeman, Gitleaks and seed checks pass.

## Hotcell alignment (PR #172)

The Hotcell integration has been rebased onto the shared Rails revision above.
`lib/fastretro/unprocessable_attachments.rb` copies
[fizzy] `saas/lib/fizzy/saas/unprocessable_attachments.rb` after namespace adaptation,
including Rails 8.2’s `.processed` call using `blob.local_io`.
The Vips initializer now skips native library configuration when Hotcell carries
the conversions. Existing account ownership, authentication and proxy-route
protections remain in front of representation processing.

[Hotcell source mapping and deployment differences](hotcell.md#fizzy-source-mapping)
documents the runtime, container and hook references. Fast Retro runs Ruby
4.0.10 in both app and Hotcell images, retains its local registry and bounded
tmpfs; builds target its ARM64 server.

## Sync with Fizzy `a56e6f485` (2026-12-20)

Ported from Fizzy `4b5c05a84..a56e6f485`:

| Fast Retro file | Source and adaptation |
| --- | --- |
| `app/models/user/email_address_changeable.rb`, `app/mailers/user_mailer.rb`, `test/models/user/email_address_changeable_test.rb` | [fizzy] `#3341` (`71db50e30`); generates the email-change confirmation token in the mailer so it stays out of job arguments and logs. |
| `lib/rails_ext/action_text_content_unrecognized_attachments.rb`, `test/lib/rails_ext/action_text_content_unrecognized_attachments_test.rb` | [fizzy] `#3298` + `#3357`; preserves unrecognized `<action-text-attachment>` tags as missing attachables and pins Rails bulk lookup. |
| `config/application.rb`, `lib/sentry_sql_redaction.rb`, `test/integration/content_parameter_logging_test.rb` | [fizzy] `#3337` (`b5033ef0e`); filters user-written content and search query params from request logs and Sentry URL/`Referer` queries. Drops Fizzy-only `login_hint`, `search_records` and `filters` SQL tables. |
| `Gemfile`, `Gemfile.lock`, `lib/fastretro/hotcell_pdf_previewer.rb`, `config/initializers/hotcell.rb`, `test/lib/fastretro/hotcell_pdf_previewer_test.rb` | [fizzy] `#3357` (`901e6f4e`); Rails `439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7` plus the `ActiveStorage::Blob#pdf?` previewer compatibility patch for `activestorage-hotcell-client 0.6.0`. |
| `hotcell/Dockerfile`, `hotcell/bin/build`, `hotcell/deploy.yml` | [fizzy] `#3320` (`21a55401e`); moves the Hotcell container image to Ruby `4.0.10` and re-pins the built ARM64 tag. |
| `Gemfile.lock` | Updates shared gems to match or advance past Fizzy `a56e6f485` (`puma 8.2.0`, `solid_queue 1.7.2`, `thruster 0.1.29`, `bootsnap 1.27.0`, `image_processing 2.3.1`, `lexxy 1.0.4`, `aws-sdk-s3 1.249.0`, `public_suffix 7.1.0`, `rubyzip 3.7.1`, `rexml 3.4.9`, `brakeman 8.1.1`, `rubocop 1.93.0`, `selenium-webdriver 4.55.0`). |
| `config/puma.rb` | [fizzy] `#3327` (`67305bee5`); adds `before_fork { Process.warmup }` and `out_of_band` major GC in non-local environments without suppressing full marks. |
| `test/application_system_test_case.rb`, `test/system/session_reset_test.rb` | [fizzy] `#3353` (`25d83552b`); clears `127.0.0.1` and `localhost` app-server origins in addition to `@reset_origin` and adds the multi-origin/multi-tab regression test. |
| `.github/workflows/{ci-checks,test,publish-image}.yml` | Sets `persist-credentials: false` on `actions/checkout@v7`. |
| `docs/{docker,kamal}-deployment.md` | [fizzy] `e472748ac`; replaces sample `SECRET_KEY_BASE` values with `<the output of bin/rails secret>`. |

Intentionally skipped: Cloudflare `ClientGeoLogging` (`#3324`, requires
`rails-structured-logging` / `logger.struct` and Loki),
`lib/rails_ext/jbuilder_dependency_tracker.rb` (no Jbuilder views in `app/`),
`zizmor` CI job (workflows use version tags for Dependabot rather than commit
SHAs), `attachable_sgid` API docs (`#3331`), OAuth/MCP/Idempotency-Key,
MySQL/`Fresh-After`/`uuid_primary_keys.rb`, outbound webhooks/push/`surfguard`,
service worker tests, and Fizzy domain features.

## Backend and architecture parity (2026-12-20)

Aligned remaining backend, runtime, Docker, observability, and account-lifecycle
foundations with Fizzy `a56e6f485`:

- **Security, Cloudflare & Docker**: `Account::JoinCode#redeem_if` race-condition
  guard and `cap_usage_limit` on `reset`; `TrackTrueClientIp` middleware
  (`CF-Connecting-IP` only, because Cloudflare passes a client-sent
  `True-Client-IP` through outside Enterprise; `Forwarded` stripping; active in
  SaaS or when `TRUST_CLOUDFLARE_CLIENT_IP=true`); `Dockerfile`
  `ca-certificates` refresh + eMudhra root CA check, `BUNDLE_WITHOUT="development:test"`,
  `.ruby-version`, and OCI labels (`O'Saasy`); `ApplicationController::RENDERING_VERSION`.
- **Active Storage & ActionText**: `ActiveStorageControllerExtensions`
  (`script_name`), `ActiveStorageDirectUploadsControllerExtensions`,
  `ActiveStorage::DiskController#show` 5-minute public caching, 48-hour direct
  upload URL expiry, `Attachments::VARIANTS` with `process: :immediately` on
  `ActionText::RichText#embeds`, `AutoLinkScrubber`, and `HtmlHelper#format_html`.
- **Observability & ops**: `Yabeda::SolidQueue` `SolidQueue.supervisor?` guard,
  `Process.warmup` in `SolidQueue.on_start`, `Yabeda::SolidCache`,
  `Yabeda::ActiveSupportCache`, `autotuner`, `mission_control-jobs` mounted at
  `/admin/jobs` behind `AdminController`, `JobMemory` / `Memory::Stats`, and
  `TrustedTypesViolationsTestHelper` for system tests.
- **Configs & Rails 8.2 cleanups**: `config/puma.rb` (CPU workers, 1 thread per
  worker, default Solid Queue in non-local OSS), `config/cache.yml`,
  `config/queue.yml`, `config/cable.yml` (`solid_cable` in dev, `test` adapter
  in test), `config/database.yml` (dev `cable` DB), `config/environments/production.rb`
  (`reading: :queue`), `config/recurring.yml` (`incineration` + env anchors),
  narrowed `filter_parameters` `code` regex, passkey config in
  `config/application.rb`, `MagicLink::Code` on `SecureRandom.base32`,
  `Account::MultiTenantable` + `config/initializers/multi_tenant.rb`,
  `Signup#full_name` max length (240), `User#name` presence, and
  `AdminController` inheriting `head :forbidden`.
- **Account cancellation & incineration**: `account_cancellations` migration,
  `Account::Cancellation`, `Account::Cancellable`, `Account::Incineratable`,
  `Account::IncinerateDueJob`, `Account::CancelSubscriptionJob` (Stripe hook in
  SaaS), `AccountMailer`, `Account::CancellationsController`, `Authorization`
  HTML redirect / JSON `403`, cancelled-account filtering on menus/join/invites,
  and the owner-only settings dialog (`toggle_enable_controller.js`).
  `Account::Export` / `User::DataExport` were intentionally excluded per user request.
