# Lustenau 0.31.9 upgrade

Staging and production run official Decidim **0.31.9** following the authorized rollouts on 2026-11-25. Technical checks passed in both environments. Alex confirmed successful login and upload tests on staging, then authorized production. The preparation below started on `upgrade/lustenau-0.31.9` from main `86ef9e52`. Myrevolution remains outside this work.

## Staging rollout, 2026-11-25

[Application MR !95](https://gitlab.webface.at/mitgestalten/decidim-lustenau/-/merge_requests/95) merged as `729c5a32ea1a7e6dd6cda8e521dd2599734675c7`. All MR jobs passed. [Main image build 29304](https://gitlab.webface.at/mitgestalten/decidim-lustenau/-/jobs/29304) succeeded, and its artifact, registry API and running pods agree on digest `sha256:8303b2adb1ab4710231e3bec90a28f0508a41e36f7f53600bdc9f2cb6b02ded0`. MR and main used identical CI-component runtime files.

Terraform !6 is merged. Protected-main plan 29297 contained exactly one Lustenau DB_MIGRATE update; apply 29298 succeeded with zero additions/deletions and one change. The live value is `RAILS_ENV=production bundle exec rails db:migrate data:migrate`. Do not replay an old 0.30-image deployment with this command.

In explicit context `kubernetes-admin@cluster1`, namespace `decidim-lustenau-staging`, old web and GoodJob were paused before backup and migration. CNPG backup `pre-0319-upgrade-20261125171349` completed at 17:13:53 UTC, Barman ID `20261125T171350`, begin/end WAL `000000860000016100000012`. [Staging job 29305](https://gitlab.webface.at/mitgestalten/decidim-lustenau/-/jobs/29305) ran with the one-off variable `AUTO_DEVOPS_ATOMIC_RELEASE=false`, avoiding an automatic return to the incompatible old image after schema changes. It succeeded at 17:16:45 UTC, Helm revision 81. Both new Deployments are 1/1 ready with zero restarts.

Verified results:

- All 39 schema and ten data migrations completed; no pending schema migrations and all ten data entries are up.
- Five users, zero groups/responses/choices and the single registration remain. History has 250 entries versus 249 before migration; the additional entry records a StaticPage created during migration. Hero, banner and HTML block IDs, ordering and fractional publication times are retained; settings hashes match the reviewed migration output.
- Ten reviewed one-time release tasks completed. Valuator/evaluation, nickname, action-log, survey-permission, deleted-user/follow and private-export corrections are recorded. Groups, SMS authorizations, deleted users, private spaces and private exports/attachments all had zero candidates. The mail-producing group aggregate and SMS revocation were skipped as inapplicable. General storage cleanup was not run.
- Homepage de/en, process index, API docs, CSS and JavaScript return 200. Empty `/assemblies.json` explains the intentional `/assemblies` HTML 404; a missing route also returns 404.
- No HTTP 500s or unexpected exception classes appeared in the new pod log sample. The observed RoutingErrors came from the expected 404 checks. GoodJob has zero unfinished/errored jobs. Actual main-image runtime versions match the target, UID is 1000, PNG conversion works and MSL is denied by the application policy.

The temporary manual staging gate is removed by the CI/documentation follow-up. Full MR/main and documentation-only main CI lint verify restored automatic staging, preserved manual production and existing timeouts. The follow-up changes no runtime source or dependencies; its push skips an unnecessary rebuild of the already verified application image.

The container scan completed but reports eight critical and 195 high Debian package findings, with no fixed package versions proposed by the report. All six packages behind the critical findings have the same versions as the pre-upgrade staging image. This is not evidence that the findings are unreachable. The full report is preserved privately for separate security follow-up. CNPG also warned that native Barman support must move to the plugin before a future 1.32 cluster upgrade; the current backup succeeded.

Private operational evidence is in the workspace `.upgrade-backups/lustenau0319-staging-20261125/`; the workspace report `LUSTENAU-031-STAGING.md` records the complete rollout. Alex confirmed successful staging login and upload tests after the technical rollout. The production rollout and its separate backup/data verification are recorded below. Real mail delivery and client-side Matomo/consent behavior remain untested.

## Production rollout, 2026-11-25

Alex authorized production after successful staging login/upload checks. The same tested image/main `729c5a32` was promoted through [100% rollout job 29309](https://gitlab.webface.at/mitgestalten/decidim-lustenau/-/jobs/29309), with `AUTO_DEVOPS_ATOMIC_RELEASE=false` for this migration run. No new image build was required. The job succeeded at 18:37:08 UTC, Helm revision 40.

Operations used context `kubernetes-admin@cluster1`, namespace `decidim-lustenau-production`. Old web and GoodJob were stopped before fresh CNPG backup `pre-0319-upgrade-20261125183409`, completed at 18:34:14 UTC. Its Barman ID is `20261125T183409`; begin/end WAL is `0000008C000001650000002C`. Backup completion and WAL metadata were verified before playing the rollout. A restore was not performed.

All 39 schema and ten data migrations completed. Both new Deployments are 1/1 ready, zero restarts, on digest `sha256:8303b2adb1ab4710231e3bec90a28f0508a41e36f7f53600bdc9f2cb6b02ded0`. No pending schema/data migrations remain. Per-record digests confirm preservation of all 84 responses, eleven options, the single registration and selected identity/password fields of all 1,079 users. There were no response choices. Raw user content and credentials were not exported. The six tracked hero/banner/HTML blocks retain their metadata and expected migrated settings; four other process-hero blocks were outside that pre-upgrade snapshot. The 1,115-byte header snippet and its digest are unchanged. PaperTrail has 7,284 entries versus 7,283 before migration, with the migration-created StaticPage accounting for the extra entry.

All ten reviewed one-time tasks listed for staging also completed on production. There are no groups, SMS authorizations, private spaces, private exports or export attachments. The two previously deleted users have no remaining checked references or associated records, so their correction task was empty. Group notification aggregates, SMS revocation and general storage cleanup were not run.

Homepage checks pass in all eight configured locales, including the Arabic native menu name. Process index, API docs, core CSS/JS and expected 404 handling pass. Matomo source remains present and the CSP is unchanged; scripts were not executed to test analytics/consent. Actual production UID 1000 and local PNG/MSL policy checks pass. The new web/GoodJob log sample contains no HTTP 500 completions or unexpected exception classes.

Fifteen **pre-existing** `ActionMailer::MailDeliveryJob` failures with `Net::ReadTimeout`, dated 2026-11-15 and 2026-11-24, remain. No new failed jobs appeared and no jobs are unfinished. Those emails were not retried. Mail transport needs a separate review; this upgrade does not establish successful delivery. Login/upload tests were performed by Alex on staging, not by the agent on production.

Private evidence is in `.upgrade-backups/lustenau0319-production-20261125/`; the workspace report is `LUSTENAU-031-PRODUCTION.md`. The CI/documentation follow-up restores automatic staging. Alex explicitly allowed this one housekeeping commit without a signature after the configured 1Password signer failed. Global Git signing remains enabled. The follow-up changes only CI and this runbook, so the deployed application image remains the one verified above.

## Updated target, 2026-11-25

Alex requested 0.31.9 instead of the earlier 0.31.7 preparation. The new application branch is `upgrade/lustenau-0.31.9`, based on fetched main `86ef9e524b708cae7a2f1c9cd7fe3c599a08ef21`. The prior uncommitted preparation is preserved in Git stash `83b5e19a0bbda87f4188e28383587fbe6d818cf5` and a private workspace backup. The separate security worktree remains untouched.

Carry forward main's Ruby 3.3.14, current security-patched gem baseline, explicit Logger loading, ImageMagick policy and child-pipeline timeout overrides. The official framework replaces the temporary 0.30 security fork; verify that its resolved dependencies do not regress the security updates in main. Node remains 22.14.0. The companion Terraform branch is now also `upgrade/lustenau-0.31.9`, based on current main, and still changes only Lustenau's `DB_MIGRATE`.

The [0.31.8 notes](https://github.com/decidim/decidim/releases/tag/v0.31.8) introduce server-side verification attempt tracking and lockout, SMS code expiration and request throttling. Review custom handlers for session-based attempt tracking. Defaults are five failed attempts, a 30-minute lock and ten-minute SMS-code validity; no custom authorization handler is present in this application's `app/` or `lib/` checkout. No live authorization or account changes are part of preparation.

The [0.31.9 notes](https://github.com/decidim/decidim/releases/tag/v0.31.9) add security and application fixes without additional named one-time actions beyond the cumulative upgrade steps. Their Gemfile example mistakenly still says 0.31.8: the application must pin **0.31.9**, not copy that example literally. Comparing the exact tags adds two relevant Core schema migrations since 0.31.7: authorization failed-attempt/lock fields and nullable action-log user fields. A third added migration belongs to Conferences, which this application does not load. There are no new engine data migrations in that tag comparison. The CTA migration now preserves existing hero settings, the banner migration tolerates a missing block, and the historical forms counter-cache migration uses migration-local models. Those upstream fixes are included in the copied application migrations and covered by the refreshed rehearsal tests.

The October observations and test results below remain historical evidence; the refreshed 0.31.9 results are recorded separately at the end. No current live-version observation is implied by updating the local lockfile.

## Baseline and target

Alex accepts Lustenau on 0.30.9. Read-only checks on 2026-10-18 independently confirmed Decidim 0.30.9, Ruby 3.3.12, Rails 7.0.8.7 and no pending schema migrations in both environments. Web and GoodJob Deployments each have their desired replica available.

| Environment | Namespace | Image commit | Public host |
| --- | --- | --- | --- |
| Staging | `decidim-lustenau-staging` | `464704b5d88a42a0cc2f76324a15c61dff3c23a7` | `lustenau-staging-org.participation.works` |
| Production | `decidim-lustenau-production` | `fc9c8862fc0ac202af1b0dd7f27c2eca8835025d` | `mitgestalten.lustenau.at` |

Operational checks use explicit context `kubernetes-admin@cluster1` and the environment's namespace. Both environments use `RAILS_ENV=production`; it does not identify the deployment target.

| Dependency | Refreshed main baseline | Prepared target |
| --- | --- | --- |
| Decidim and bundled engines | Security fork 0.30.9, `a01873761bc05359ec5937268c0d982e1d3bfdbf` | Official RubyGems 0.31.9, all 21 framework specs from the same release/source |
| Ruby / Node | 3.3.14 / 22.14.0 on refreshed main | Retain; validate the actual BuildKit image |
| Rails | 7.0.8.7 | 7.2.4 |
| Shakapacker | 7.2.3 | Matching Ruby/npm 8.3.0 |
| Decidim Awesome | 0.13.2 | 0.14.5, whose declared Decidim range is >= 0.31, < 0.32 |
| Amazon Translate | 0.3.2 | Retain provisionally; verify enqueueing and persistence with a stubbed AWS client |
| GoodJob | 3.99.1 | Retain initially; verify Rails 7.2 boot and worker execution before deciding on a separate update |

Official 0.31.9 requires Ruby `~> 3.3.0` and Shakapacker `~> 8.3.0`. The remaining 0.30 fork patch is therefore unnecessary. Do not create another framework fork branch unless a reproducible blocker appears. Amazon Translate's permissive `decidim-core >= 0.27.0` constraint is not evidence of working 0.31 compatibility.

## Application work

### Replace secrets access while preserving configuration

Rails 7.2 removes the old secrets API. Audit every `Rails.application.secrets` reference, including the Decidim initializer, production SMTP settings and storage configuration. Use the exact 0.31.9 defaults/templates as the reference, rather than copying current `develop` files. Set `config.load_defaults 7.2` and document any deliberate compatibility settings.

Do not simply delete the custom initializer: it also enables Amazon Translate, preserves HERE v3 configuration and registers application packs. The live translation service is enabled in both environments, but neither native translation environment variable is currently present.

| Existing behavior | Required preservation/check |
| --- | --- |
| Amazon Translate enabled, `Decidim::AmazonTranslate::AmazonTranslator`, zero delay | Retain a small explicit initializer or provision `DECIDIM_ENABLE_MACHINE_TRANSLATION` and `DECIDIM_MACHINE_TRANSLATION_SERVICE` before removing those settings; test job persistence without an AWS request |
| Custom MinIO/Garage storage | Preserve `STORAGE_PROVIDER`, `MINIO_*`, endpoint, region and `force_path_style`; do not substitute upstream AWS variable names blindly |
| Existing sessions and encrypted data | Preserve the existing `SECRET_KEY_BASE`; never rotate it as part of this upgrade |
| SMTP | Preserve working credentials/domain and verify boolean `SMTP_STARTTLS_AUTO` handling; review current TLS settings explicitly rather than silently changing delivery behavior |
| Redis Sentinel cache and Action Cable | Preserve master names, Sentinel hosts, credentials and independent cache/cable settings |
| HERE maps | Preserve existing v3 static handling and `MAPS_API_KEY`; test static maps and any dynamic/geocoding use |
| Local packs and GoodJob | Preserve asset registration, `:good_job` adapter, worker command and probes |

The running global locale catalog is `bs, ca, cs, de, en, es, fr, hr, it, nl, pl, pt, ro, el, sl, sr-CS, tr-TR, ar-SA, fa-IR, uk`. Production selects `de, en, bs, sr-CS, tr-TR, ar-SA, fa-IR, uk`; staging selects `de, en`. Preserve these codes and their stored organization settings. Recheck upstream locale files, parent-language loading, native menu names, placeholders and custom customer wording against 0.31.9. EMVI's Arabic issue is a regression case, not a reason to copy its customer translations wholesale.

Review the custom main header, mini footer and mailer layout against 0.31.9. Keep API documentation generation and ignored generated assets. The nil-query translation-bar problem still exists in inspected upstream 0.31.9; retain the application guard until the target regression check demonstrates it is redundant.

### Header snippets and stored HTML

Production has one organization with 1,115 bytes of header snippets, two script tags and a Matomo reference. Staging has no header snippet. Only metadata was inspected; the stored snippet was not exported.

The 0.31.5 release warns about stricter snippet handling. Exact 0.31.9 source still renders the saved organization header snippet through the public head partial, so an automatic disappearance of existing scripts is not established. Test both rendering and the relevant system-organization edit/save path. Preserve analytics/consent behavior using a reviewed application integration if needed; do not disable sanitization globally. An empty staging header cannot validate production's Matomo integration. Use a synthetic reviewed fixture with external requests blocked before deciding whether an application change is necessary.

Published HTML blocks inspected in production contain no style/script/SVG tags. Two are preserved `html_1` process-group blocks from the previous plugin removal. Verify their owner, publication, ordering, translated content and rendering through the new migrations. Do not reintroduce Alternative Landing.

### Assets and CI

Main already follows `gitlab.webface.at/components/rails-deploy/pipeline@buildkit` with deployment enabled, feature-branch builds and persistent Webpack cache. Preserve those choices. Align gem/npm Shakapacker, generated packages, binstubs and Webpack configuration; perform a fresh production compilation that cannot reuse incompatible Shakapacker 7 output. Check API docs, service worker, custom fonts, maps and error pages. Keep generated builds, machine-specific files and `public/sw.js*` ignored.

## Migration inventory and rehearsal

Comparing the installed engines' upstream source directories between v0.30.9 and v0.31.9 finds **34 new framework schema migration files and 10 data migration files**. This is a source comparison, not the final application's pending-migration count. Record the actual copied migrations and module additions after dependency resolution. Review substantive changes to historical migrations separately from generated timestamp/comment noise.

Relevant changes include user-group conversion, valuation/evaluation and endorsement/like renaming, questionnaire answers becoming responses, meeting registration/reminder changes, homepage block changes and organization short names. Review the OAuth changes even if no provider is currently used. Deprecated collaborative drafts/polls are not assumed to be removed in 0.31.

Read-only candidate inventory on 2026-10-18:

| Data | Staging | Production | Acceptance implication |
| --- | --- | --- | --- |
| Processes / assemblies | 4 / 0 | 10 / 0 | Preserve visibility and component ownership |
| Questionnaires / answer rows | 5 / 0 | 10 / 84 | Demonstrate conversion of all 84 answers without changing associations or content |
| Meeting registrations / polls | 1 / 0 | 1 / 0 | Preserve the registration; check reminder conversion |
| User groups / group memberships | 0 / 0 | 0 / 0 | No group mail/conversion candidates at inspection time |
| Valuation assignments / old valuation action logs / old valuation versions | 0 / 0 / 0 | 0 / 0 / 0 | Expected empty conversion tasks; recheck before execution |
| Taxonomies / filters / metrics / collaborative drafts | 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 | Expected empty candidates; do not infer other installations are empty |
| Uppercase nicknames / SMS authorizations / private exports | 0 / 0 / 0 | 0 / 0 / 0 | Expected empty corrective tasks |
| Deleted users / old unattached blobs | 0 / 0 | 2 / 20 | Inspect task-specific eligibility; no blanket deletion |

The production components are five meetings, one page, nine proposals and two surveys. Staging has two meetings, three proposals and one survey. Recheck counts immediately before migration; these are mutable observations.

Create separate empty-schema and synthetic-data rehearsals, using a new database such as `lustenau_031_data_rehearsal`. Do not reuse or overwrite the 0.30 rehearsal. Seed representative answers, registrations, translated content, published group HTML blocks, users and history. Disable outbound mail and external integrations. Migrate schema and data, assert association/content preservation and repeat migration execution to check idempotence. A synthetic rehearsal does not prove every production record will migrate; live pre/post counts remain required. Do not copy production personal data into a local fixture without separate authorization.

The 0.30 PaperTrail conversion completed, apart from one explicitly skipped legacy `Decidim::AssembliesSetting` record. Keep that documented exception and verify no new conversion errors. The previous recovery export covers 18 of the original 19 unattached objects, with one already missing. It does not cover the current 20 candidates. Preserve that recovery evidence and leave storage cleanup outside this upgrade.

### Release tasks to review and record per environment

The 0.31.0 instructions and subsequent patch notes require an explicit task review in addition to schema migration:

- `data:migrate`, including the later forms answer/response conversion, with recorded status before and after.
- `decidim:upgrade:decidim_update_valuators`, `decidim:upgrade:decidim_action_log_valuation_assignment` and `decidim:upgrade:decidim_paper_trail_valuation_assignment`.
- `decidim:upgrade:fix_nickname_casing`, `decidim:upgrade:fix_action_log` and `decidim_surveys:upgrade:fix_survey_permissions`.
- `decidim:upgrade:clean:invalid_private_exports` and `decidim:upgrade:clean:remove_private_exports_attachments` only after task-specific eligibility/recovery review.
- `decidim:verifications:revoke:sms` only if applicable; revocation changes user access.
- `decidim:upgrade:user_groups:remove` requires special care: the aggregate task can send email/reset-password instructions. With zero groups, record the empty candidate check and skip the mail-producing aggregate rather than executing it blindly.
- 0.31.3 follow-ups: `decidim:upgrade:remove_deleted_users_left_data` and `decidim:upgrade:fix_deleted_private_follows`. The two deleted-user records do not establish what those tasks will remove; inspect first.

Resolve task ordering and exact behavior against the installed 0.31.9 code during rehearsal. Remove obsolete metrics job scheduling if present. Do not introduce the new optional inactive-account deletion cron without a retention decision. Record successful, inapplicable and deferred tasks separately; do not equate an empty schema-migration list with completion of this checklist.

## Infrastructure and deployment sequence

The existing Lustenau Terraform override runs only `RAILS_ENV=production bundle exec rails db:migrate`. The 0.31 deployment must also run data migrations. After rehearsing the order, prepare a Lustenau-specific change to run `RAILS_ENV=production bundle exec rails db:migrate data:migrate`, then inspect the complete refreshed OpenTofu plan. Do not change the shared default for other applications or archived installations. Any new environment-variable requirements must be included in that scoped plan and applied before the application depends on them. The scoped Terraform edit is now prepared on its own branch. Its full refreshed plan contains exactly one in-place update to Lustenau’s `DB_MIGRATE`, no additions/deletions and no other resource changes. Formatting/validation pass with existing provider deprecation warnings. No apply has been performed. Review a fresh plan again before applying.

Coordinate the Terraform apply and application merge: the old 0.30 application does not provide the new `data:migrate` task. After applying this variable, do not rerun an old application deployment pipeline; proceed with the tested 0.31 image. A rollback to 0.30 must also restore the compatible migration command and matching database state.

1. Implement on a new upgrade branch from current main. Resolve the official bundle and modules; finish secrets/configuration, assets and focused regression checks. Document the final dependency and migration diff.
2. Prepare the Terraform prerequisite and inspect its full plan. Validate parent, generated MR and main CI configurations. An MR build must publish/test the image without deploying it; main retains staging deployment and manual production promotion.
3. Obtain a green real BuildKit image build. Verify container startup, migration command, GoodJob, compiled assets and API docs with disposable services. Use the tested image digest for deployment evidence.
4. Before staging migration, record a fresh completed CNPG backup and recovery prerequisites. The previous staging backup waiver concerned EMVI 0.30 and does not apply to this new upgrade. Confirm object-storage recovery coverage and estimate downtime from rehearsal.
5. Prevent old web/worker code from processing requests/jobs against the changed schema during migration. Settle the maintenance/worker pause and resume sequence against the existing deploy jobs; do not assume a rolling image update is sufficient for renamed tables. Apply infrastructure prerequisites, then merge/push only when staging deployment is authorized.
6. Check staging migration/data-migration status, logs, GoodJob errors, row preservation and one-time tasks. Verify public pages, maps, multilingual menus/headings, survey rendering, HTML blocks, Awesome behavior, API docs, error pages and analytics fixture behavior. Alex performs login and upload checks; do not automate those live flows.
7. Promote production separately after staging acceptance and a fresh production CNPG backup. Record before/after counts, image digest, schema/data status, task results and integration acceptance. Do not trigger real notification/translation/mail jobs as test traffic without coordination.

Rollback must cover the database and matching application image together if schema/data conversions are incompatible with 0.30. An old image alone is not a recovery plan. Confirm CNPG restore target, required downtime, storage consistency and preservation of writes made after backup before production promotion.

## Implementation completion gates

- [x] Official 0.31.9 bundle, matching asset packages and compatible modules resolved locally.
- [x] Secrets access removed; local configuration and regression checks cover storage, locales, translation, maps, SMTP and Sentinel.
- [x] Empty-schema and synthetic-data rehearsals and scoped release-task checks pass; real-data acceptance remains pending.
- [ ] Fresh assets, Zeitwerk, focused regressions and real BuildKit image build pass.
- [ ] Scoped Terraform prerequisite reviewed/applied, deployment/migration ordering validated.
- [ ] Staging accepted, including Alex's login/upload checks and production-relevant analytics validation.
- [ ] Production backed up/promoted/accepted; final release tasks and inventory recorded.

## Historical 0.31.7 implementation results, 2026-10-18

The final bundle resolves official Decidim 0.31.7, Rails 7.2.4, Shakapacker 8.3.0 and Awesome 0.14.5. Ruby 3.3.12, Node 22.14.0, Amazon Translate 0.3.2, GoodJob 3.99.1 and Sentry 5.23.0 remain. No framework Git dependency or local Bundler source override remains. All seven application `@decidim/*` npm dependencies are pinned to 0.31.7 and the direct Shakapacker npm dependency to 8.3.0.

`config/secrets.yml` is removed. The Decidim initializer now contains only the application locale catalog, Amazon Translate defaults, HERE fallback and existing CSP additions. Other standard settings use 0.31 ENV support. `config/application.rb` admits regional root languages **after** `decidim_core.setup_i18n`; doing this only in the file initializer was insufficient because the engine overwrote it. The real locale helper now returns `العربية` for `ar-SA` without adding `ar` to the selectable catalog.

SMTP follows the target generator, including a real boolean STARTTLS setting. With the currently absent `SMTP_STARTTLS_AUTO`, the new default is `true` (automatic negotiation when advertised); explicit `false` is honored and tested. Existing `openssl_verify_mode: 'none'` is retained. No mail was sent. Review actual mail delivery during coordinated staging acceptance. Storage keeps the existing MinIO/Garage names, private/signed behavior and path-style URLs; no bucket ACL/public-access/CORS change is included. Legacy SHA1-derived cookies are accepted through rotation while new cookies use Rails 7.2 defaults; the existing deployment `SECRET_KEY_BASE` must remain unchanged.

The generator installed **37 new schema migrations: 32 framework migrations plus five Awesome migrations**. Both empty 0.30.9 schema and populated synthetic 0.30.9 rehearsals completed schema migration and all **10 data migrations**, loaded from the installed engines. Data migrations are not copied into the app's `db/data`; `db/data_schema.rb` records their current version. Repeating `db:migrate data:migrate` performs no further migrations and reports all ten as up.

The synthetic fixture contains 84 answers with choices, one meeting registration, an existing process-group `html_1` block and historical answer references. Tests confirm their new associations/content, including attachment and PaperTrail type repair. The first minimal fixture lacked the hero/banner blocks required by upstream migrations; it was corrected to reflect the blocks confirmed present in both real organizations, then recreated and migrated successfully from the beginning. No application migration patch or live block creation was needed. Preserve that presence check before deployment. Nine substantive historical migration updates remain; 492 comment-only rewrites were restored.

The former Git-checkout `packages/` copies are removed from tracking because npm release packages now provide them. CI's ESLint and Stylelint inputs use `node_modules/@decidim/...` instead. BuildKit, the `@buildkit` reference, feature-branch builds, persistent Webpack cache and deployment policy remain enabled. The cache keys already include the dependency lockfiles.

Validation completed locally:

- Portable Bundler resolution/install and clean `npm ci --include=dev` passed.
- Fresh production assets compiled successfully, including API docs, with two Webpack size warnings; production Zeitwerk passed. Generated output stays ignored.
- `script/verify_031_upgrade.rb`: **12 tests, 2,070 assertions**, no failures/errors. It covers all 84 response/choice associations, registration/reminder conversion, group HTML, historical type repairs, stubbed Amazon enqueue/persistence, saved snippet public rendering and system edit/save, legacy signed/encrypted cookies, regional menu names, reviewed translation calls across all 20 configured languages, public homepage rendering in the eight production languages and scoped release tasks with empty candidates.
- `script/verify_031_runtime.rb`: **4 tests, 25 assertions in each of two production-boot scenarios**, both passing. Dummy credentials and an unreachable DB verify SMTP defaults/explicit false, Sentinel, GoodJob configuration, HERE and signed path-style MinIO URLs. No upload or external request occurs.
- GoodJob 3.99.1 started under production Rails 7.2, processed one synthetic translation-persistence job on its dedicated local queue and shut down cleanly with cron disabled. The resulting synthetic field value was verified.
- GitLab CI lint passed without warnings/errors for the parent and generated MR/main configurations. The MR configuration excludes deploy jobs; main includes staging and manual production rollouts. No pipeline was started. The inspected component runtime archive SHA256 was `3d84004ad4db7c3f7ae7ad54b8be041f34d26eaf29801517f7846f275c78808b`; the floating component branch can change before publication, so recheck then.
- The full refreshed OpenTofu plan shows only the expected Lustenau `DB_MIGRATE` update; it has not been applied.

A real CI image build, container/Kubernetes acceptance, fresh backups, live release tasks, production Matomo/consent behavior and Alex's login/upload tests remain pending. Local Rails tests are not evidence that a remote image was published or deployed. npm reports 100 findings, including three critical; no broad or forced audit fix was applied.

### Locale compatibility corrections

`config/locales/zz.lustenau_031_compatibility.yml` contains 180 small parameter/label repairs across the 20 configured languages. They target reviewed 0.31.7 call sites: import notices, onboarding links, debate actions/events, meeting reminders/confirmation, proposal import results, taxonomy sortitions and budget selection messages. Existing customer wording and locale files remain intact. A broad comparison against English produced many false positives because actual callers supply more parameters than English uses; it was **not** used to rewrite the whole catalog.

`script/fix_031_locale_interpolations.rb` is gated to 0.31.7 and makes those reviewed corrections reproducible. Its default is a read-only report; `WRITE_LOCALE_FIXES=1` writes the dedicated override file. The post-generation idempotence check reports zero further corrections. German statistics wording is not forcibly copied from EMVI. This is compatibility work, not another historical-stock locale cleanup.

### Reproducing the rehearsals

Use the repository's mise runtime. The local PostgreSQL 14 cluster is isolated at `/private/tmp/lustenau031-pg`, Unix socket `/private/tmp/lustenau031-pg/socket`, port 55440, role `decidim_upgrade`. It listens on no TCP address. It was stopped after validation; start that isolated cluster again before rerunning database checks. The temporary Garage port-forward used for the Terraform plan was also closed. These checks use synthetic records only; PostgreSQL 16/Kubernetes image validation is still part of staging acceptance.

`script/seed_031_rehearsal.rb` must run as standalone Ruby against an **empty** `lustenau_031_data_rehearsal` database; it refuses existing tables. It loads main's 0.30.9 schema and recorded migrations before seeding. `REHEARSAL_EMPTY=1` selects a separate `lustenau_031_empty_rehearsal` database and skips seeding. Neither path accepts arbitrary customer DB names. Do not use the 0.30 seed script for this rehearsal.

With that local PostgreSQL service and an empty database already created:

```sh
mise exec -- ruby script/seed_031_rehearsal.rb
RAILS_ENV=test DISABLE_SPRING=1 SENTRY_DSN='' AWS_EC2_METADATA_DISABLED=true \
  DATABASE_URL='postgresql:///lustenau_031_data_rehearsal?user=decidim_upgrade&host=/private/tmp/lustenau031-pg/socket&port=55440' \
  mise exec -- bin/rails db:migrate data:migrate
```

After a separate production asset build, use the same test environment/URL plus dummy AWS region/keys (`AWS_REGION=eu-central-1`, `AWS_ACCESS_KEY_ID=local-test`, `AWS_SECRET_ACCESS_KEY=local-test`) with `mise exec -- bin/rails runner script/verify_031_upgrade.rb`. That verifier refuses non-test or non-rehearsal connections, uses the test mail/job adapters and rolls test changes back. It requires the ignored production asset manifest and generated API docs. The locale generator can be checked with an unreachable local DB URL; it reads no database records.

The runtime verifier also refuses any URL except `postgresql://127.0.0.1:1/lustenau_runtime_check` in production. Supply only its documented synthetic values from the assertions: dummy SMTP at `smtp.example.org:2525`, user/password `runtime-user`/`runtime-password`, domain `example.org`, `STORAGE_PROVIDER=minio`, MinIO endpoint `https://storage.example.org`, bucket `runtime-bucket`, dummy credentials and region `eu-central-1`, `MAPS_API_KEY=runtime-map-key`, `DECIDIM_DEFAULT_LOCALE=de`, `SECRET_KEY_BASE_DUMMY=1`, empty Sentry DSN and disabled AWS metadata lookup. Run once without translation/STARTTLS overrides and once with both set to `false`.

## Refreshed 0.31.9 validation, 2026-11-25

The local bundle and npm lockfiles now target official 0.31.9. Ruby is 3.3.14 in the Gemfile, lockfile, `.ruby-version`, mise configuration and CI. Rails remains 7.2.4, Shakapacker 8.3.0, Awesome 0.14.5, Amazon Translate 0.3.2 and GoodJob 3.99.1. The security-updated shared gems from main are retained or increased, including concurrent-ruby 1.3.8, net-imap 0.5.15, Nokogiri 1.19.7, rack 2.2.26, aws-sdk-s3 1.235.0, css_parser 3.4.0, loofah 2.25.3 and rexml 3.4.4.

There is one explicit compatibility exception: rack-proxy resolves **2.0.1 on main -> 0.8.3** because the exact official Decidim 0.31.9 gemspec requires `~> 0.8.3, < 1.0` for Shakapacker compatibility. No other shared dependency version decreases. Do not claim the entire dependency set is unchanged. The production configuration tests verify no dev-server configuration and no `Shakapacker::DevServerProxy` middleware; the application has no custom Rack proxy use. The [maintainer's policy](https://github.com/ncr/rack-proxy/blob/master/SECURITY.md) gives 0.8.x critical fixes only. Keep this exception visible in future dependency reviews rather than overriding the official constraint or silently returning to a framework fork.

Main's Logger loads, ImageMagick policy and CI timeout overrides remain intact. A native ImageMagick check converted a benign 1x1 PNG and rejected MSL through the retained policy. This is local evidence; the actual Debian package version in the next CI image remains to verify. The separate security worktree was only inspected and was not modified.

Completed checks for the updated target:

- Bundle resolution/install and clean `npm ci --include=dev` pass. A local charlock_holmes build needed ICU 78/C++17 flags to replace stale host ICU paths; these were command-scoped and are not committed as build configuration.
- **39 new schema migrations**, comprising 34 installed-framework migrations and five Awesome migrations, pass from both empty and synthetic 0.30.9 baselines. All **ten** engine data migrations pass; repeat execution is a no-op. Ten substantive historical migration updates are retained; comment-only rewrites are removed.
- **17 focused tests / 2,092 assertions** pass. The earlier 84 response/choice, registration, HTML, locale, header, cookie and translation checks remain. New checks cover persisted verification failures, lock/unlock/reset, rejection of an expired synthetic verification code without sending SMS, preservation of pre-existing hero settings, an organization missing its banner block and nullable action-log user columns.
- **Six production-configuration tests / 33 assertions in each of two scenarios** pass, including ImageMagick policy loading and absence of the development proxy. They use dummy credentials and an unreachable local DB; they perform no upload or external request.
- Fresh production assets/API docs compile with two Webpack size warnings; production Zeitwerk passes.
- A production-mode GoodJob worker processes one synthetic persistence job on a dedicated queue with cron disabled, then exits cleanly. No mail or AWS request is sent.
- All 180 compatibility locale entries were regenerated from the 0.31.9 runtime after removing the old generated override file, and the report is idempotent. Customer locale files are unchanged.
- GitLab CI lint passes for parent and generated MR/main child configurations, including main's 75-minute build and 45-minute RuboCop timeout overrides. Main does not activate MR quality jobs; MR configuration excludes deployment jobs. The inspected floating component runtime SHA256 is `b5bb065b40586cc843823a190fd53b2f369ceb4b7a3bee2f2e187bfcff726bab`. No pipeline was started.
- The full refreshed OpenTofu plan, now based on infrastructure main `6478265`, contains exactly one in-place change to Lustenau's `DB_MIGRATE`, with no additions/deletions or other changes. No apply was performed. Private plan evidence is under `/private/tmp/lustenau0319-tf-mxyize_8/` and must not be committed.

The target's npm audit reports 88 findings (3 low, 45 moderate, 37 high, 3 critical); no forced/broad audit fix is included. The remaining rollout gates are unchanged: real CI image build and inspection, a fresh pre-staging backup/recovery check, coordinated migration/web/worker ordering, staging acceptance and a separate production decision. Login and live-upload tests stay with Alex. Recheck the current deployments and backup state at that point; neither is established by these local tests.

The same guarded local rehearsal database names and commands above are retained. The seed script now reads main `86ef9e52` and adds a second synthetic organization without a banner. The prior 0.31.7 stash and private backup preserve the original preparation, so the retargeting does not discard that evidence.

## References

- [0.31.0 upgrade instructions](https://github.com/decidim/decidim/releases/tag/v0.31.0).
- Patch notes: [0.31.1](https://github.com/decidim/decidim/releases/tag/v0.31.1), [0.31.2](https://github.com/decidim/decidim/releases/tag/v0.31.2), [0.31.3](https://github.com/decidim/decidim/releases/tag/v0.31.3), [0.31.4](https://github.com/decidim/decidim/releases/tag/v0.31.4), [0.31.5](https://github.com/decidim/decidim/releases/tag/v0.31.5), [0.31.6](https://github.com/decidim/decidim/releases/tag/v0.31.6), [0.31.7](https://github.com/decidim/decidim/releases/tag/v0.31.7), [0.31.8](https://github.com/decidim/decidim/releases/tag/v0.31.8), [0.31.9](https://github.com/decidim/decidim/releases/tag/v0.31.9).
- [Exact 0.31.9 core dependencies](https://github.com/decidim/decidim/blob/v0.31.9/decidim-core/decidim-core.gemspec), [Awesome 0.14.5 dependencies](https://rubygems.org/gems/decidim-decidim_awesome/versions/0.14.5), [Amazon Translate 0.3.2 dependencies](https://rubygems.org/gems/decidim-amazon_translate/versions/0.3.2).
- Local application baseline: `doc/upgrade-0.30.md`; workspace completion evidence: `../LUSTENAU-030-PRODUCTION.md`; historical operations: `../decidim-wiki/Update-Decidim-Version.md`. Older commands must be reconciled with the target release and current BuildKit deployment.


## Publication and staging authorization, 2026-11-25

Alex authorized committing/pushing both candidate branches, opening the application and infrastructure MRs, verifying the real image build, and then coordinating the staging deployment. This does not authorize production promotion. Preserve signing and the protected infrastructure pipeline workflow. Inspect the exact plan before apply and take a fresh successful staging CNPG backup before changing schema. Staging web/GoodJob were read-only checked on main `86ef9e52`, 1/1 ready each, with a healthy three-instance `postgres` cluster. The latest completed scheduled backup observed was 2026-11-22; create a new pre-upgrade backup near rollout rather than treating that observation as the deployment backup.

The existing 0.30 staging application must be quiesced before the renamed tables change: temporarily pause the web deployment and GoodJob worker after recording replicas, then run the migration/deployment through the authorized GitLab main pipeline and resume with the new image. Do not pause production. Record actual commit, pipeline, image digest, backup and migration/task outcomes separately after observation. Login and live uploads remain Alex's checks.


The child pipeline now conditionally includes `.gitlab/upgrade-staging-gate.yml` on the default branch only. It changes the existing Auto DevOps staging job to a blocking manual job, preserving its script/rules. MR children never include that file, so publication still cannot add a deploy job to an MR. This temporary gate permits building the main image before pausing the old staging web/worker. Remove the conditional include and gate file in a follow-up after upgrade acceptance to restore automatic staging.
