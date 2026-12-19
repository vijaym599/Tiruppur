# PROGRESS.md - Tiruppur Line Manager

## Repository state (verified)
- **App**: `tiruppur_line_manager` (Android-focused Flutter app; web/windows scaffolds also present).
- **Workspace**: `D:\Tiruppur` — **is a git repo** (the older note saying "not a git repo" was stale).
- **Baseline commit**: `0a856a1` — contains the full app shell, core features, hardening work and its tests.
- **HEAD at resume**: `12dc07c` — Phase 2 plus partial Phase 3 localization; Phase 3, Phase 4 and Phase 5 work is now in the working tree (uncommitted).
- **Flutter/Dart**: Flutter 3.47.7 stable / Dart 3.13.5 (verified in Phase 0).
- **State/local DB**: Provider + `ChangeNotifier`, `sqflite`, session in `SharedPreferences`; local-first/offline.
- **Localization**: `l10n.yaml`, `lib/l10n/app_en.arb`, `lib/l10n/app_ta.arb`, generated `app_localizations*.dart`.

## Phase 0 – Inspection & architecture planning (completed)
- Inspected structure, dependencies, Android config, DB schema, repositories, screens, tests.
- Confirmed baseline functionality: local auth/session + seeded manager, role shell, master data, orders/assignments, worker submissions, approvals, payments/earnings, reports/dashboard, core-utils tests.
- Recorded architecture target (incremental, no big rewrite): `core/`, `data/database`, `data/models`, `data/repositories`, `features/<feature>`, `l10n/`; Provider controllers where useful; transactional SQLite writes and idempotent payment actions.
- Recorded DB design and role plan (manager vs worker), and initial issues/risks.

## Phase 1 – Hardening (completed, included in commit `0a856a1`)
Verified as already present in the committed code; not repeated in this session:
- **DB/repository tests**: `test/data/business_rules_test.dart` (9 tests) with `test/helpers/test_db.dart` (`sqflite` in-memory test DB).
- **Rule fixes/hardening**: duplicate active submission guard; approved-quantity validation (>0 and <= submitted); post-paid-week approval blocked; rate-snapshot preservation; double-payment/duplicate-link prevention; paid-record immutability; friendly DB-constraint errors (`error_mapper.dart`, `app_exception.dart`).
- **Role/ownership guards**: `lib/core/utils/authz.dart` (`requireManager`, `requireWorkerOwner`) used by repositories.
- **Admin UX**: manager password change, worker password reset, login activate/deactivate in dashboard/workers screens.
- **Localization groundwork**: ARB resource set expanded (EN/TA keys for all screens); login, shell, dashboard and workers screens wired to `AppLocalizations`.

## Phase 2 – Localization completion (was interrupted; completed in this session)
### State found at start of this session
- `lib/l10n/app_en.arb` already contained `noStatusSubmissions` (committed).
- `lib/l10n/app_ta.arb` had a UTF-8 BOM; generated `app_localizations*.dart` were stale (missing the `noStatusSubmissions` getter already present in the ARBs).
- `lib/features/approvals/approvals_screen.dart` had only the `app_localizations.dart` import added; the remainder of the prepared `_phase2_patch.ps1` was still unapplied.
- `flutter analyze` (baseline): 4 issues — unused import in `payments_screen.dart` and 3 `use_build_context_synchronously` infos in `orders_screen.dart`, `payments_screen.dart`, `styles_screen.dart`.
- `flutter test` (baseline): 11/11 passing.

### Completed now (Phase 2 only)
- `lib/l10n/app_ta.arb`: removed UTF-8 BOM.
- `lib/l10n/app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_ta.dart`: `noStatusSubmissions` getter/implementations added; verified byte-identical to a fresh `flutter gen-l10n` run (generated files are in sync with both ARBs).
- `lib/features/approvals/approvals_screen.dart`: fully wired to `AppLocalizations` — review sheet (title, date/qty/rate, quantity/note labels, Reject/Approve, success messages), status segments, error/empty states, list rows, and manager-only gate. Actor/messenger are captured before async gaps.
- Phase 2 verification cleanup (pre-existing Phase 1 lint leftovers, minimal fixes only):
  - Removed unused `error_mapper.dart` import from `lib/features/payments/payments_screen.dart`.
  - Captured `AppState.currentUser` before async gaps in `orders_screen.dart`, `payments_screen.dart`, `styles_screen.dart` (no behavior change).
- **Not touched**: business rules, repositories, DB schema, Phase 1 tests, screens outside the Phase 2 patch, and all Phase 3 items.

### Phase 2 verification (final)
- `flutter gen-l10n`: PASS — generated files unchanged; ARB/Dart getters in sync.
- `dart format .`: PASS — 32 files formatted; `payments_screen.dart` reformatted; follow-up `dart format --output=none --set-exit-if-changed .` → 0 changed.
- `flutter analyze`: **PASS — No issues found!**
- `flutter test`: **PASS — 11/11 tests**
  - `test/data/business_rules_test.dart`: 9/9 (submission duplicates, approval rules, earnings/rate snapshot, double payment, post-paid policy, authz guards, friendly constraint errors).
  - `test/core_utils_test.dart`: 2/2 (password hash verify, week key format).
- Runtime Android device/emulator QA: **NOT RUN** (deferred to Phase 3; no device in this environment).

## Phase 3 – Completed in this session (resumed from an interrupted state)
### State found at resume
- `git status` was clean; HEAD was `12dc07c` ("progress: update translations for Tamil language"), which had **already** localized operations, styles, orders, worker submissions, payments and the reports app bar/tabs, and added `styleWise`/`noStyleProduction*` ARB keys plus a fourth reports tab.
- The interruption point was `lib/features/reports/reports_screen.dart`: `_StyleReport` was referenced at line 62 but never defined; report bodies still had hardcoded English, two mojibake `•` sequences, no filters, and manager queries were called without the actor (which violates repository authz).
- `flutter analyze` at resume: 2 issues (`_StyleReport` undefined; unused `l10n` in `_WeeklyReport`).
- Last completed task before the interruption: screen localization for operations/styles/orders/submissions/payments plus shared widgets and report ARB keys (do not repeat).

### Completed now (Phase 3, reports only)
- `lib/features/reports/reports_screen.dart`: fully wired to `AppLocalizations` — tabs, filter labels, all report cards/empty states, error states (`errorPrefix`/`retry`), worker self report, localized status chips, and the mojibake `•` separators fixed.
- Implemented the missing `_StyleReport`: groups approved submissions by style, with expandable order/operation/worker detail lines and completed/approved piece counts plus currency totals.
- Added report filters for **week / worker / style / operation** (all values derived from approved submissions; current week always offered). Filters apply to all four manager tabs. Added `allWeeks`, `allWorkers`, `allStyles`, `allOperations`, `weekLabel` to both ARBs (EN/TA) and regenerated `app_localizations*.dart`.
- Manager report queries now pass `AppState.currentUser` as actor; worker role no longer starts an unauthorized manager future.
- Verification cleanup: `dart format .` reformatted 4 screens left unformatted by HEAD (`orders`, `payments`, `styles`, `worker_submissions`); no behavior change.

### Phase 3 verification (final)
- `flutter gen-l10n`: PASS — generated files updated for the 5 new keys and are in sync with both ARBs.
- `dart format --output=none --set-exit-if-changed .`: PASS — 32 files, 0 changed.
- `flutter analyze`: **PASS — No issues found!**
- `flutter test`: **PASS — 11/11 tests** (`business_rules_test.dart` 9/9, `core_utils_test.dart` 2/2). No business rules, repositories or DB schema changed in this session.
- `flutter build apk --debug`: **PASS** — `build\app\outputs\flutter-apk\app-debug.apk` (Gradle emitted only an Android SDK XML-version warning).
- Android emulator/device QA: **NOT RUN** — `flutter devices` reports only Windows/Chrome/Edge; no Android emulator or device is available in this environment.

## Phase 4 – Master data reliability (completed in this session)
### Scope
- Phase 4 only: Worker Management, reusable Stitching Operations and Style-wise Operation Rates. No Phase 5 work started.
- No DB schema or migration was needed; existing `workers`, `operations`, `style_operations`, `order_assignments`, `production_submissions`, `users`, `payment_records` tables and repositories were reused.

### Completed
- **Worker Management** (`repositories.dart`, `workers_screen.dart`):
  - Repository validation for required worker name (max 80 chars), optional phone (7–15 digits), case-insensitive duplicate worker names, manager-only writes, and not-found updates.
  - Worker-scoped reads: `listWorkers`/`getWorker` accept an actor; worker accounts only receive their own record, managers see all.
  - Deactivation is a flag-only operation (`setWorkerActive`): production submissions, earnings and payment records are never deleted.
  - Login creation remains optional; duplicate usernames are pre-checked before the worker row is saved, usernames have a 3-character minimum, and the password minimum is unchanged.
  - Fixed the previous unconditional login deactivation on worker save. Deactivating a worker disables login; reactivating a profile no longer silently re-enables a login that was separately turned off.
  - Added worker search (name/phone/skill), Active/Inactive filter, deactivation confirmation, login reset/active actions, localized form validation, error/retry state and no-match empty state.
- **Stitching Operations** (`repositories.dart`, `operations_screen.dart`):
  - Repository validation for name, non-negative finite default rate, case-insensitive duplicate names, manager-only writes and not-found updates.
  - Referenced operations cannot be renamed or deleted; `deleteOperation` checks style mappings, assignments and submissions and throws `operation_in_use`.
  - Deactivation preserves the reusable operation row and all historical references.
  - Added baniyan operation examples as helper text, search, Active/Inactive filter, rate validation, deactivation confirmation and friendly error messages.
- **Style-wise Operation Rates** (`repositories.dart`, `work_repositories.dart`, `styles_screen.dart`, `orders_screen.dart`):
  - `upsertStyleOperation` validates the rate and verifies style/operation existence; it only changes `style_operations.rate`.
  - `addAssignment` no longer accepts a caller-supplied rate. It resolves the latest `style_operations.rate`, checks style/operation consistency plus active worker/operation status, and stores it as `rate_snapshot`. Existing assignment snapshots and approved earnings are never rewritten.
  - Added manager-only rate editing, operation-name search inside a style, guarded mapping removal (`mapping_in_use` when assignments exist), error/retry state, and friendly failure snackbars.
  - Orders assignment dialog now passes the actor for worker lookup and shows friendly errors instead of letting repository failures escape.
- **Localization**: added EN/TA keys for search, filters, duplicates, invalid names/phones/usernames, operation examples, deactivation confirmations, in-use messages and rate editing; regenerated `app_localizations*.dart`.
- **Testing**: added `test/data/phase4_master_data_test.dart` (7 tests) covering worker create/edit/deactivate, preserved history, duplicate/invalid workers, operation creation/rate validation, reusable baniyan operations, referenced-operation guards, style-rate mapping, latest-rate snapshots, manager/worker authorization, own-record visibility and duplicate login usernames. `test/data/business_rules_test.dart` was updated only for the new `addAssignment` signature (rate snapshot is now repository-resolved).

### Phase 4 modified files (uncommitted)
- `lib/data/repositories/repositories.dart`
- `lib/data/repositories/work_repositories.dart`
- `lib/features/workers/workers_screen.dart`
- `lib/features/operations/operations_screen.dart`
- `lib/features/styles/styles_screen.dart`
- `lib/features/orders/orders_screen.dart`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_ta.arb`
- `lib/l10n/app_localizations.dart`
- `lib/l10n/app_localizations_en.dart`
- `lib/l10n/app_localizations_ta.dart`
- `test/data/business_rules_test.dart`
- `test/data/phase4_master_data_test.dart` (new)
- `PROGRESS.md`
- Phase 3 files (`lib/features/payments/payments_screen.dart`, `lib/features/reports/reports_screen.dart`, `lib/features/submissions/worker_submissions_screen.dart`) remain modified in the same working tree but were not changed for Phase 4.

### Phase 4 verification (final)
- `flutter gen-l10n`: **PASS** — generated files in sync with both ARBs.
- `dart format lib test`: **PASS** — 33 files, 0 changed on the final run.
- `flutter analyze`: **PASS — No issues found!**
- `flutter test`: **PASS — 18/18 tests** (`business_rules_test.dart` 9/9, `core_utils_test.dart` 2/2, `phase4_master_data_test.dart` 7/7).
- `flutter build apk --debug`: **PASS** — `build\app\outputs\flutter-apk\app-debug.apk`.
- No commit was created; all Phase 3 + Phase 4 changes remain uncommitted.

### Pending / strict stop
- On-device Android QA of manager/worker workflows and Tamil rendering/fonts is still not run; no emulator or device is available here.
- Post-paid-week adjustment flow remains **deferred by design**; paid records stay immutable and approvals for a paid week stay blocked.
- Optional: dedicated widget tests for report filters and master-data search UI.
- Phase 5 was completed in this session; see the Phase 5 section below.

## Phase 5 – Production orders & worker assignments (completed in this session)
### Scope
- Phase 5 only: Production Order Management, Worker Assignments and Production Tracking. No Phase 6 work started.
- Reused the v1 schema; no migration was needed. `orders`, `order_assignments`, `production_submissions`, `styles`, `operations`, `style_operations` and `workers` tables were reused.

### Completed
- **Order management** (`work_repositories.dart`, `orders_screen.dart`):
  - Create/edit/view orders with order number, customer, style, quantity, due date and status.
  - Validation for required order number/customer, 40/120-character limits, positive quantity, `yyyy-MM-dd` due date, `open`/`closed` status, existing style and case-insensitive duplicate order numbers.
  - Order search plus status/style/due-from/due-to filters and a clear-filters action.
  - Safe status transitions through `setOrderStatus` (`open` ↔ `closed`) with confirmation dialogs; closing blocks new assignments and worker submissions but never deletes records.
  - Orders with any production submission lock order number, style and quantity; customer, due date and status remain editable.
- **Assignments** (`work_repositories.dart`, `orders_screen.dart`):
  - `addAssignment` validates order/style/style-operation/operation compatibility, active worker, active operation, active style and open order inside a transaction.
  - Duplicate worker + style-operation assignments in the same order are rejected with `duplicate_assignment`; the DB unique constraint remains as the final guard.
  - New assignments still snapshot the latest `style_operations.rate`; existing `rate_snapshot` values are untouched by later rate changes.
  - Assignment dialog shows the current applicable rate and explains that the snapshot is stored; already-assigned operations are hidden for the selected worker.
  - Assignment list shows worker, operation, rate snapshot, order quantity and localized Active/Inactive chip. Manager actions support activate/deactivate and guarded removal.
  - `setAssignmentStatus` changes only the status flag. Deactivating/reactivating never rewrites the worker, operation, rate or submissions. `removeAssignment` is refused when submissions exist (`assignment_in_use`).
- **Production tracking** (`work_repositories.dart`, `orders_screen.dart`):
  - Added `orderProgress(orderId)` with order-level assigned/submitted/approved/pending pieces plus operation-wise and worker-wise breakdowns. Order list rows also expose submitted/approved/pending aggregates.
  - Submitted, approved and pending quantities are kept separate; rejected submissions are not approved production.
  - No `assigned_quantity` column exists, so no migration was introduced. Assigned pieces are derived conservatively: one order quantity per active operation; per worker, exact assigned pieces are reported only for operations with a single active assignee, while shared operations are reported separately to avoid double counting.
  - `SubmissionRepository.submit` now validates that the assignment matches the worker/order/operation, is active, and belongs to an open order, and enforces a per-operation order-quantity limit across all workers in a transaction.
- **UI/UX**: Apple-inspired cards/chips/progress indicators, English/Tamil labels, existing theme support, search/filters, confirmation dialogs, validation, loading/error/empty states and manager-only actions.
- **Localization**: added Phase 5 EN/TA keys for order filters/edit/progress, rate snapshot hint, assignment status actions and validation/error messages; regenerated `app_localizations*.dart`.
- **Testing**: added `test/data/phase5_orders_assignments_test.dart` (11 tests) covering validation/duplicates, history locks, status transitions/closing, filters, multiple operations/workers, latest snapshots, duplicate/invalid assignments, submission preservation, progress calculations, quantity limits, inactive/closed submission guards and manager/worker authorization.

### Business-rule decisions
- Order numbers are unique case-insensitively; `order_no`, `style_id` and `quantity` become immutable once any submission exists because historical records reference them. Customer/due date/status corrections remain allowed.
- Closing an order is reversible and non-destructive; closed orders reject new assignments, reactivation of inactive assignments and new submissions.
- Assignment identity is `(order_id, worker_id, style_operation_id)`. A worker may take several operations in one order; several workers may share one operation.
- Status changes are the only supported assignment update. Rates are never edited in place; new assignments resolve the latest rate and keep their own snapshot.
- Production limits are per order + operation (not globally across different operations), because each baniyan operation processes the same pieces. Rejected submissions do not consume the limit.
- Multi-step writes (`saveOrder`, `setOrderStatus`, `addAssignment`, `removeAssignment`, `setAssignmentStatus`, `submit`) run in SQLite transactions. Historical production, approvals, earnings and payment records are never deleted or rewritten.

### Phase 5 modified files (uncommitted)
- `lib/data/repositories/work_repositories.dart` (extended from Phase 4)
- `lib/features/orders/orders_screen.dart` (extended from Phase 4)
- `lib/l10n/app_en.arb`
- `lib/l10n/app_ta.arb`
- `lib/l10n/app_localizations.dart`
- `lib/l10n/app_localizations_en.dart`
- `lib/l10n/app_localizations_ta.dart`
- `test/data/phase5_orders_assignments_test.dart` (new)
- `PROGRESS.md`
- Phase 3/4 files other than the two listed above remain modified in the same working tree but were not changed for Phase 5.

### Phase 5 verification (final)
- `flutter gen-l10n`: **PASS** - generated files in sync with both ARBs.
- `dart format lib test`: **PASS** - 34 files, 0 changed on the final run.
- `flutter analyze`: **PASS - No issues found!**
- `flutter test`: **PASS - 29/29 tests** (`business_rules_test.dart` 9/9, `core_utils_test.dart` 2/2, `phase4_master_data_test.dart` 7/7, `phase5_orders_assignments_test.dart` 11/11).
- `flutter build apk --debug`: **PASS** - `build\app\outputs\flutter-apk\app-debug.apk`.
- Phase 3-5 code is committed in `6e39314` (working tree clean at Phase 6 resume).

### Pending / strict stop
- On-device Android QA of manager/worker workflows and Tamil rendering/fonts is still not run; no emulator or device is available here.
- No dedicated widget tests for order search/filters, progress UI or master-data search UI yet.
- Repository validation/fallback errors remain English strings shown through friendly snackbars; form labels and common prompts are localized.
- Post-paid-week adjustment flow remains **deferred by design**; paid records stay immutable and approvals for a paid week stay blocked.

## Phase 6 – Worker Production Entry (completed, verified existing implementation)
### Scope / resume check
- Phase 6 only. Resumed from clean `main` at `6e39314`; no uncommitted/stashed Phase 6 work and no separate Phase 6 spec file in the repo.
- Reviewed the existing implementation against the "Worker Production Entry" scope; required behavior was already present. No application code changes were made and no features were repeated/rebuilt.

### Verified existing implementation (preserved)
- **Worker entry UI** (`lib/features/submissions/worker_submissions_screen.dart`): worker "My Work" screen lists active open-order assignments for the signed-in worker, opens a submit dialog (work date + completed pieces + rate snapshot context), validates quantity, shows loading/error/empty states, refresh, and submission history with pending/approved/rejected status.
- **Role/ownership/UI gating** (`lib/features/shell/app_shell.dart`, screen guards): worker shell exposes "My Work"; manager is shown the manager-only submissions view; worker data is scoped to the signed-in worker.
- **Repository/business rules** (`lib/data/repositories/work_repositories.dart`): `listAssignmentsForWorker`/`listForWorker`/`submit` enforce worker ownership (`Authz.requireWorkerOwner`). `submit()` runs in a SQLite transaction and validates positive quantity, assignment/worker/order/operation match, active assignment, open order, duplicate active submission per assignment+date, and per-operation order-quantity cap across workers (rejected submissions do not consume the cap).
- **Safety/integrity preserved**: no schema/migration changes; no Phase 1-5 business rules changed; approvals, paid-week immutability, and rate snapshots remain unchanged.
- **Localization**: submission/worker-entry labels and messages are wired to `AppLocalizations` (EN/TA ARBs/generated files already in sync).

### Phase 6 verification (this session)
- `dart format --output=none --set-exit-if-changed .`: **PASS** (34 files, 0 changed).
- `flutter analyze`: **PASS — No issues found!**
- `flutter test`: **PASS — 29/29 tests** (`business_rules_test.dart` 9/9, `core_utils_test.dart` 2/2, `phase4_master_data_test.dart` 7/7, `phase5_orders_assignments_test.dart` 11/11).
- `flutter build apk --debug`: **PASS** — `build\app\outputs\flutter-apk\app-debug.apk` built (Gradle reported an Android SDK XML-version warning only; build completed).

### Pending / strict stop
- On-device Android/emulator QA of worker/manager workflows and Tamil rendering/fonts is still **NOT RUN** (no Android device/emulator available in this environment).
- No dedicated widget tests for worker submission UI flows (repository/business-rule coverage exists).
- Phase 7 is recorded in the section below.

## Phase 7 - Manager Verification & Approval (completed)
### Scope / resume check
- Phase 7 only. Resumed from existing Phase 6 state; reused the existing submission/approval flow and did not rebuild completed features.
- Implemented only the remaining manager verification/approval requirements listed in the Phase 7 prompt.

### Completed
- **Manager review filters** (`lib/data/repositories/work_repositories.dart`, `lib/features/approvals/approvals_screen.dart`): `listForReview` and the Approvals UI support status, week, date, worker, order, style and operation filters; status includes pending/approved/rejected/all.
- **Submission details**: review cards/dialog show worker, operation, order/style, work date, submitted quantity, approved quantity, rate snapshot and calculated approved earnings.
- **Approval validation**: repository transaction requires approved quantity greater than zero and not greater than submitted quantity; optional notes are stored. UI validates quantity before submit.
- **Rejection validation**: rejection reason is required at both UI and repository level.
- **History/integrity**: added `submission_reviews` history rows (manager id/name, date/time, action, previous/new status, submitted/approved quantities, notes) and review history display in the Approvals UI. DB version bumped to 2 with a safe additive migration for `reviewed_by`; existing records are preserved.
- **Safety**: `Authz.requireManager` on review/history/correction methods, transactional status updates, pending-only guard prevents duplicate actions, and paid-week/payment-linked records block approval/rejection and correction reopening.
- **Safe correction workflow**: `reopenForCorrection` reopens a reviewed submission for re-review and writes a correction history row without deleting/overwriting prior review history.
- **Earnings**: unchanged approved quantity x existing rate snapshot calculation remains the source for weekly earnings; added regression coverage.
- **Localization**: added EN/TA strings and regenerated l10n files; existing Light/Dark/System theme behavior and app navigation/design are preserved.

### Phase 7 verification (final)
- `flutter gen-l10n`: **PASS** - generated files in sync with both ARBs (no untranslated messages).
- `dart format --output=none --set-exit-if-changed .`: **PASS** - 34 files, 0 changed.
- `flutter analyze`: **PASS - No issues found!**
- `flutter test`: **PASS - 33/33 tests** (`business_rules_test.dart` 13/13, `core_utils_test.dart` 2/2, `phase4_master_data_test.dart` 7/7, `phase5_orders_assignments_test.dart` 11/11). Added Phase 7 tests cover approval validation, required rejection reason, authorization, duplicate review protection, history preservation, paid-week protection, safe correction and review filters.
- `flutter build apk --debug`: **PASS** - `build\app\outputs\flutter-apk\app-debug.apk` (Gradle reported an Android SDK XML-version warning only; build completed).
- Changed files are uncommitted in the working tree; no commit was created for Phase 7.

### Pending / strict stop
- On-device Android/emulator QA of manager approval/rejection/filter/correction flows and Tamil rendering/fonts is still **NOT RUN** (no Android device/emulator available in this environment).
- No dedicated widget tests for the new Approvals filter/history UI flows (repository/business-rule coverage exists).
- **Phase 8 is NOT started.** No Phase 8 work was performed.

## Known issues / risks
- Local-only auth with default manager credentials visible on the login screen.
- Role enforcement is repository-level for data access but navigation/UI gating remains in screens.
- All feature screens are now wired to `AppLocalizations`; no dedicated report filter/aggregation, master-data search or order/progress widget tests yet, and no on-device Tamil font/render check yet.
- Repository-level validation/fallback errors are English strings shown through friendly snackbars; form labels and common validation prompts are localized.
- No Android runtime QA performed (debug APK builds successfully); no CI configured.
- `_phase2_patch.ps1` is the prepared Phase 2 patch script and is kept in the repo as a record of the interrupted work.
