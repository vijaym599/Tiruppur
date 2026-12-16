# PROGRESS.md - Tiruppur Line Manager

## Phase 0 – Project Inspection & Architecture Planning (completed)

### Project snapshot
- **App**: `tiruppur_line_manager` (Android-focused Flutter app; web/windows scaffolds also present)
- **Workspace**: `D:\Tiruppur` (not a git repo)
- **Flutter/Dart (verified)**: Flutter 3.47.7 stable, Dart 3.13.5, DevTools 2.60.0
- **Entry point**: `lib/main.dart`
- **State mgmt**: `provider` + `ChangeNotifier` (`lib/core/app_state.dart`)
- **Local DB**: `sqflite` (`lib/data/database/app_database.dart`), session via `shared_preferences`
- **Localization scaffold**: `l10n.yaml` + `lib/l10n/app_en.arb`, `lib/l10n/app_ta.arb` + generated `app_localizations*.dart`
- **Theme**: Light/Dark/System via `AppTheme` + `AppState.themeMode`

### Existing functionality (already present in codebase)
- **Auth/session**: Local username/password login, salted SHA-256 hash (`crypto`), seeded default manager (`manager` / `manager123`), session persisted in `SharedPreferences`, logout.
- **Roles**: Manager/Worker role model (`UserRole`) with UI-level role gating in shell/screens.
- **Master data**: Workers (with optional worker-login creation), garment styles, stitching operations (default rate), style-operation rate mapping.
- **Orders/assignments**: Order creation (open/closed), assignment of worker + style-operation to order, rate snapshot stored on assignment.
- **Worker submissions**: Worker sees active assignments, submits completed quantity by work date; submission stored with week key and pending status; duplicate active submission guarded (app check + DB unique partial index).
- **Manager approvals**: Pending/approved/rejected review list; approve with approved quantity + note; reject with note.
- **Payments/earnings**: Weekly summaries from approved submissions (`approved_qty * rate_snapshot`); payment record generation/refresh; mark paid; double-pay protection via `payment_items.submission_id UNIQUE` and paid-record guard.
- **Reports/dashboard**: Manager dashboard stats, weekly/worker-wise/operation-wise reports; worker self summary/history.
- **Tests**: `test/core_utils_test.dart` covers password hash verify and week-key format.

### Inspection findings / issues
- **Stale PROGRESS claims previously**: old PROGRESS said "6 analyze infos" and "scaffolded empty workspace"; current verification shows `flutter analyze` = no issues, `flutter test` = 2 passing. Codebase is already feature-rich (not Phase 0-only).
- **Architecture drift**: Business logic is mostly in screens/repositories with direct SQL; repositories are concrete (no interfaces), making testing/mocking harder. `AppState` owns only auth/theme/locale; screen data is fetched ad-hoc.
- **DB/testing gap**: No DB/repository tests for core rules (duplicate submission, approval constraints, rate-snapshot preservation, double-payment, paid-record immutability). `sqflite` is used directly; no `sqflite_common_ffi` bootstrap for desktop/tests (current tests avoid DB).
- **Desktop/Android mismatch risk**: Android-only product target, but Windows/web scaffolds remain. DB path uses `getApplicationDocumentsDirectory()` (fine for Android; desktop behavior depends on path_provider/ffi setup).
- **Localization incomplete**: EN/TA ARB files and delegates exist, but most UI strings are hardcoded English; Tamil ARB content needs on-device/font/render verification.
- **Security/UX gaps**: Default manager credentials shown on login screen; no password-change/reset UI; no user-management screen; role checks are UI-only; local-only auth (acceptable for offline Android MVP, not multi-device).
- **Workflow gaps/risks**: No order edit flow (only open/close); no submission edit/delete; approving qty 0 is currently allowed by validation; if new approvals happen after a week is marked paid, the existing paid record is not mutated (safe) but new payable items for that same week need a clear handling strategy; duplicate order number surfaces as raw DB error.
- **Code quality**: Some UI text has minor encoding/symbol inconsistencies to verify on device (currency/date separators). No CI, no git history.

### Proposed architecture (target for next phases)
- **Keep**: Flutter + Provider + sqflite + local-first offline architecture (fits Android-only, single-device factory use).
- **Structure (incremental, no big rewrite)**:
  - `lib/core/` constants, utils, theme, widgets, error/result types.
  - `lib/data/database/` DB open/migrations/seed.
  - `lib/data/models/` immutable entities + map/row mappers.
  - `lib/data/repositories/` feature repositories (auth/master/order/submission/payment/report); add small interfaces only where tests need seams.
  - `lib/features/<feature>/` screen + controller/notifier for complex screens (move SQL orchestration out of widgets gradually).
  - `lib/l10n/` complete localization wiring.
- **State**: Keep Provider/ChangeNotifier; introduce per-feature controllers for Orders/Approvals/Payments to avoid setState-heavy data logic and improve testability.
- **Offline strategy**: SQLite as source of truth; all writes transactional; idempotent payment actions; deterministic week-key/date-key utilities; no network dependency.

### Database design (current + planned hardening)
- **users** (id PK, name, username UNIQUE, password_hash, salt, role, worker_id FK->workers, is_active, created_at)
- **workers** (id PK, name, phone, skill, is_active, created_at)
- **styles** (id PK, code UNIQUE, name, description, is_active, created_at)
- **operations** (id PK, name UNIQUE, default_rate, is_active, created_at)
- **style_operations** (id PK, style_id FK, operation_id FK, rate, UNIQUE(style_id,operation_id))
- **orders** (id PK, order_no UNIQUE, customer_name, style_id FK, quantity, status, due_date, created_at)
- **order_assignments** (id PK, order_id FK, worker_id FK, style_operation_id FK, operation_id FK, rate_snapshot, assigned_date, status, UNIQUE(order_id,worker_id,style_operation_id))
- **production_submissions** (id PK, assignment_id FK, worker_id FK, order_id FK, operation_id FK, quantity, work_date, week_key, status, submitted_at, reviewed_at, reviewer_note, approved_quantity; UNIQUE partial index on (assignment_id,work_date) where status in pending/approved)
- **payment_records** (id PK, worker_id FK, week_key, gross_amount, status, paid_at, note, created_at, UNIQUE(worker_id,week_key))
- **payment_items** (id PK, payment_record_id FK, submission_id UNIQUE FK, amount)
- **Planned hardening**: add explicit migration/version tests, add indexes for reporting lookups as needed, enforce FK-safe delete policy in UI, define post-paid approval handling (new record/adjustment policy), consider audit timestamps for user actions.

### Role access plan
- **Manager**: manage workers/styles/operations/rates, orders/assignments, review approvals, payments, reports, admin actions (password reset/deactivate).
- **Worker**: view own assignments, submit production, view own earnings/payment history/reports only.
- **Enforcement**: UI navigation gating now; add repository-level guard checks for sensitive mutations (role/ownership) in next hardening phase.

### Development phase roadmap
- [x] Phase 0: Inspection, architecture plan, PROGRESS update.
- [x] Phase 1 (baseline already present): Auth/session/role shell + seeded manager.
- [x] Phase 2 (baseline already present): DB schema + master data.
- [x] Phase 3 (baseline already present): Orders/assignments.
- [x] Phase 4 (baseline already present): Worker submissions.
- [x] Phase 5 (baseline already present): Manager approvals.
- [x] Phase 6 (baseline already present): Payments/earnings.
- [x] Phase 7 (baseline already present): Reports/dashboard polish baseline.
- [ ] Phase 8 (next): Hardening - DB/repo tests, bug/rule fixes, localization wiring, admin UX, Android QA.

### Completed tasks (this phase)
- Inspected project structure, dependencies, Android config, localization, DB schema, repositories, screens, and tests.
- Ran environment/verification commands (`flutter --version`, `dart --version`, `flutter analyze`, `flutter test`).
- Updated `PROGRESS.md` with inspection-based findings and roadmap.

### Pending tasks
1. Add repository/DB tests for duplicate submission, approval rules, earnings calculation, rate-snapshot preservation, double-payment prevention, paid-record immutability.
2. Fix post-paid-week approval/payment policy (define and implement safe behavior).
3. Wire UI strings to `AppLocalizations` (EN/TA) and verify Tamil rendering on Android.
4. Add manager admin actions: change/reset password, deactivate/reactivate login, safer order edit/close rules.
5. Add style-wise report and improve report filters (week/worker/style/operation).
6. Add repository-level role/ownership guards and user-facing error mapping (DB constraint -> friendly message).
7. Run Android emulator/device manual QA for full workflow.

### Known issues / risks
- No runtime Android QA performed in this environment.
- DB business rules lack automated tests.
- Localization not wired through UI.
- Local-only auth with visible default credentials.
- Potential edge case: approvals after paid week need explicit product rule.

## Verification (Phase 0)
- `flutter --version` : PASS (Flutter 3.47.7 / Dart 3.13.5)
- `dart --version` : PASS (3.13.5)
- `flutter pub get` : previously recorded as OK in environment (lockfile present)
- `flutter analyze` : PASS (No issues found)
- `flutter test` : PASS (2/2 tests)
- Runtime device/emulator QA: NOT RUN (not executed in this environment)
