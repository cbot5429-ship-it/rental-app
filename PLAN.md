# PLAN.md — Rental App build log, workflow, and agent operating procedure

This is the single source of truth for **what has been built**, **how work must be done**, and **what every agent must record after changing app files**.

> **MANDATORY FOR ALL AGENTS**
>
> 1. Read this file before changing any app file.
> 2. Update this file after changing any app file.
> 3. Work in phases. Do not mix later-phase work into the current phase.
> 4. Mobile and web have equal priority.
> 5. Verify with format + analyze + tests + hot reload/restart + runtime-error check.
> 6. Do not commit or push unless the user explicitly asks.
> 7. Treat unfamiliar files as user work. Inspect before deleting or overwriting.

---

## 0. Snapshot at the time this file was created

- **Date:** 2026-11-29
- **Repository:** `/home/zero/rental-app`
- **Branch:** `main`, tracking `origin/main`
- **Latest commit:** `a4528f3 BIG CHANGES`
- **Working tree:** clean at that commit; this `PLAN.md` is the first new local change afterwards
- **Package name:** `flutter_application_1`
- **Flutter:** 3.50.0 stable
- **Dart:** 3.14.0
- **Supabase project ref:** `dbxsriopvtqdddbuysek`
- **Supabase URL:** `https://dbxsriopvtqdddbuysek.supabase.co`
- **Theme:** Material 3, violet primary `#5B3FA8`, Plus Jakarta Sans
- **Current live data:** 5 profiles, 2 admins, 50 properties, 1 report
- **Admins:**
  - `cbot5429@gmail.com` — Dev
  - `dexhorox@gmail.com` — Dev Harshit Sharma

### Currently running web session (ephemeral — always rediscover)

```sh
flutter run -d web-server --web-port 5555 --web-hostname 0.0.0.0
```

The debug/service URIs change every run. At the time of writing:

- DTD URI: `ws://127.0.0.1:35707/ffOKPopxl_Q=`
- App URI: `ws://127.0.0.1:39959/rfINJW1X7Wk=/ws`

Do **not** hardcode these. Use the reconnect procedure in section 2.

---

## 1. Agent operating rules

### 1.1 Files covered by this rule

Any change to these paths requires a `PLAN.md` update:

- `lib/**`
- `test/**`
- `supabase/**`
- `assets/**`
- `pubspec.yaml`, `pubspec.lock`
- `analysis_options.yaml`
- `.github/**`
- `.opencode/**`
- `driver_main.dart`
- `README.md`, `PLAN.md`

### 1.2 Before making changes

1. Read this entire file, especially the phase status and known-issue sections.
2. Run `git status --short --branch` and inspect any existing local changes.
3. Inspect the files you are about to touch. Do not assume they are pristine.
4. Identify which phase the request belongs to. Do not pull later-phase work forward.
5. If the task touches Supabase schema, policies, functions, or seed data:
   - Load the `supabase` skill.
   - Load the `supabase-postgres-best-practices` skill.
   - Inspect existing tables before changing anything.
   - Prefer an idempotent migration in `supabase/migrations/`.
   - Apply with `apply_migration`, not ad-hoc one-off SQL, when creating a source-of-truth migration.
6. If the task is a Dart/Flutter code change, prepare to hot reload/restart afterwards.

### 1.3 While making changes

- Match existing naming, style, folders, and widget patterns.
- Keep page-level navigation declarative:
  - Use GoRouter `context.go()` for page changes.
  - Use `Navigator.pop()` only for dialogs, bottom sheets, and overlays.
  - Do not reintroduce `Navigator.push()` for page navigation.
- Keep unbounded `ListView`/`GridView` out of `SingleChildScrollView` unless `shrinkWrap: true` is set.
- Never rely on `auth.currentUser!`; use `AuthSession` helpers.
- Never trust client-side `is_admin` for authorization. Database RPCs are authoritative.
- Keep mobile and web layouts both working.
- Keep accessibility semantics and responsive behavior when editing UI.

### 1.4 After making changes

Run, in order:

```sh
cd /home/zero/rental-app
dart format lib test
flutter analyze
flutter test
```

Expected baseline: **0 analyze errors** and **all tests passing**. Infos are tolerated but should not be increased carelessly.

Then reconnect Dart tooling and verify the live app:

1. `dtd` → `listDtdUris`
2. `dtd` → `connect` with the workspace-matching URI
3. `dtd` → `listConnectedApps`
4. `hot_reload` with the listed app URI
5. `hot_restart` with the listed app URI
6. `get_runtime_errors` → must report no runtime errors

Finally, append a new entry to the **Agent change log** in section 9.

### 1.5 Permissions / environment

- No `sudo` access. Never run `sudo`.
- Try up to three non-sudo alternatives first (local venv, project-local installs, `~/.local`, etc.).
- If truly blocked, stop and give the user the exact `sudo` command to run themselves.
- Prefer `/tmp/opencode` for temporary files.
- No commits/pushes unless explicitly requested.

---

## 2. Reconnect / verification procedure

The web-server debug session is recreated whenever `flutter run` restarts. Use this exact sequence:

```text
1. tools.dart.dtd({ command: "listDtdUris" })
2. tools.dart.dtd({ command: "connect", uri: "<matching WS URI>" })
3. tools.dart.dtd({ command: "listConnectedApps" })
4. tools.dart.hot_reload({ appUri: "<app WS URI>", clearRuntimeErrors: true })
5. tools.dart.hot_restart({ appUri: "<app WS URI>" })
6. tools.dart.get_runtime_errors({ appUri: "<app WS URI>", clearRuntimeErrors: false })
```

Prefer a DTD instance whose workspace root is `/home/zero/rental-app`. Home-directory URIs usually belong to an IDE-launched app.

When investigating a package dependency, use the Dart MCP package tools (`read_package_uris`, `rip_grep_packages`) rather than guessing paths.

---

## 3. Architecture and conventions

### 3.1 Folder layout

```text
lib/
  main.dart                  Supabase init, global error boundary, theme selection
  router/app_router.dart     GoRouter routes, redirects, auth revision notifier
  models/                    Property, Profile, PropertyFilter
  providers/                 Riverpod providers (services, auth, search, etc.)
  services/                  Injectable Supabase service classes
  screens/                   Full-page UI
  widgets/common/            Shared design-system widgets
  theme/                     Colors, spacing, typography, ThemeData
  utils/                     Formatting helpers

supabase/migrations/         Source of truth for schema, RLS, RPCs, seed data
test/                        Widget, provider, model, service, routing tests
.github/workflows/ci.yml     Analyze, test, web build
assets/                      Logo and fonts
```

### 3.2 Dependency injection

Static services were converted to injectable instances. All services are constructed from `supabaseClientProvider` in `lib/providers/service_providers.dart`.

Services:

- `FavoriteService`
- `MessageService`
- `ReviewService`
- `MaintenanceService`
- `RentalRequestService`
- `ImageService`
- `PropertyQueryService`
- `AdminService`

Tests can override `supabaseClientProvider` with a fake client.

### 3.3 Auth and routing

- `initialLocation: '/'`
- Public routes: `/`, `/login`, `/signup`
- Protected routes redirect to `/login?from=<encoded original location>`
- Successful login resumes `from` if it is a safe local path
- `authRevision` notifies GoRouter when Supabase auth state changes
- `/properties/:id` falls back to `_PropertyDetailLoader` for deep links, with Retry
- `/properties/:id/gallery` is a real URL-backed route

Routes currently defined:

```text
/                    LandingScreen (public)
/login               LoginScreen
/signup              SignUpScreen
/home                HomeScreen
/properties           PropertyListScreen (q, type query params)
/properties/:id      PropertyDetailScreen or loader
/properties/:id/gallery FullScreenGallery
/favorites           FavoritesScreen
/inbox               InboxScreen
/chat/:id            ChatScreen
/profile             ProfileScreen
/owner               OwnerDashboardScreen
/owner/requests      IncomingRequestsScreen
/my-requests         MyRequestsScreen
/admin               AdminGuard > AdminDashboardScreen
/admin/reports       AdminGuard > AdminReportsScreen
/compare             CompareScreen
/add-property        AddPropertyScreen
```

### 3.4 Supabase configuration

Config comes from compile-time defines with local defaults:

```sh
flutter run \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

Defaults are in `lib/main.dart`. The publishable key is client-visible by design; RLS and server-side authorization protect data, not key obscurity.

### 3.5 Error handling

- `runZonedGuarded` catches async errors.
- `FlutterError.onError` logs framework errors.
- `PlatformDispatcher.instance.onError` logs platform errors.
- `reportError()` is the single hook for future Sentry/Crashlytics integration.
- Global error boundary was added to avoid silent failures.

### 3.6 Design system

Shared widgets in `lib/widgets/common/` include:

- `AppSurfaceCard`, `AppContent`, `AppSectionHeader`
- `AppLoading`, `AppSkeleton`, `AppAsyncView`
- `AppEmptyState`, `AppErrorState`, `AppSnack`
- `AppAvatar`, `AppLogo`, `AppStatusChip`
- `form_validators.dart`, `password_strength_meter.dart`
- `admin_guard.dart`

Important: `PropertyListSkeleton` must keep `shrinkWrap: true`. Removing it reintroduces the dead-page layout bug.

---

## 4. Supabase state

### 4.1 Migrations (source of truth)

Applied and recorded migrations:

1. `20261128075025_baseline_schema.sql`
   - Core tables: `profiles`, `properties`, `favorites`, `conversations`, `messages`, `rental_requests`, `maintenance_requests`, `reviews`, `reports`, `device_tokens`
   - `new-user` trigger mirrors `auth.users` into `public.profiles`
   - RLS policies for public reads, owner writes, participant-only chat, own favorites/requests/reviews/reports
   - Storage bucket `property-images` is public with owner-folder upload policy
2. `20261129090000_admin_dashboard.sql`
   - Private `SECURITY DEFINER` helpers:
     - `private.is_admin(uuid)`
     - `private.assert_admin()`
     - `private.admin_dashboard_overview()`
     - `private.admin_reports()`
     - `private.admin_dismiss_report(uuid)`
     - `private.admin_delete_listing(uuid)`
   - Public `SECURITY INVOKER` wrappers:
     - `admin_dashboard_overview`
     - `admin_reports`
     - `admin_dismiss_report(p_report_id uuid)`
     - `admin_delete_listing(p_report_id uuid)`
   - Blocked self-promotion via profile UPDATE
   - Revoked `public.handle_new_user()` execution from `anon` / `authenticated`
3. `20261129120000_seed_catalog.sql`
   - Idempotent demo catalog seed
   - Tops up existing listings to at least 3 images, descriptions, and amenities
   - Inserts 24 curated listings keyed by stable title, so re-running does not duplicate
   - Normalizes `New Delhi` / `Delhi,India` to `Delhi`

4. `fix_rls_initplan_and_fk_indexes` (applied 2026-11-30)
   - Rewrote 6 RLS policies on `maintenance_requests` and `rental_requests` to use `(select auth.uid())`
   - Added 10 covering indexes for unindexed foreign keys
   - Dropped unused `properties_price_idx`
5. `consolidate_properties_select_policies` (applied 2026-11-30)
   - Consolidated duplicate authenticated SELECT policies on `properties` into one policy

### 4.2 Admin RPCs

All admin data access goes through `AdminService` RPC calls:

```dart
overview()                       // admin_dashboard_overview
reports()                        // admin_reports
dismissReport(id)                // admin_dismiss_report
deleteListingForReport(id)       // admin_delete_listing
```

`AdminGuard` only controls UX. Real authorization is enforced in the database RPCs. Non-admin callers get `42501 Admin access required`.

### 4.3 How to make someone admin in the GUI

1. Open `https://supabase.com/dashboard/project/dbxsriopvtqdddbuysek`
2. Go to **Authentication → Users**.
3. Search the email and copy the user’s UUID.
4. Go to **Table Editor → public → profiles**.
5. Filter `id` by that UUID.
6. Edit the row and turn **is_admin** on.
7. Save.
8. Have the user sign out/in or refresh the app, because `profileProvider` caches the profile.

SQL equivalent:

```sql
update public.profiles
set is_admin = true
where id = (
  select id
  from auth.users
  where lower(email) = lower('someone@example.com')
);
```

### 4.4 Seed catalog

Current catalog:

| Listing type | Listings | Featured | Photos per listing |
|---|---:|---:|---:|
| rent | 27 | 3 | 3–4 |
| buy | 12 | 4 | 3–4 |
| commercial | 11 | 4 | 3–4 |

Cities: Bangalore, Delhi, Hyderabad, Mumbai, Chennai, Kolkata, Pune.

Every listing has a description, amenities, price, city, pincode, and property type. Existing user-uploaded images were preserved; the seed only tops up rows with fewer than 3 images.

### 4.5 Live data notes

- `dexhorox@gmail.com` was promoted to admin on 2026-11-29.
- One report currently exists:
  - id `0fc6cd28-c94c-448c-8e42-50d82fb072ee`
  - reason `expensive`
  - property `5BHK Farmhouse for Sale in Chattarpur`
- Do **not** dismiss/delete that report without user direction; it is useful for verifying the admin moderation flow.

---

## 5. Roadmap and phase status

### Completed before the current phase

- Base Flutter project and Supabase integration
- Material 3 theme, violet `#5B3FA8`, Plus Jakarta Sans
- Shared component/design-system layer
- Riverpod architecture and service layer
- Screen redesigns across the app
- Loading/empty/error states, motion, responsive layouts, accessibility semantics
- Security/RLS baseline
- CI workflow

### UI batches 1–4 — completed

- Property card and detail image overflow fixes
- Form and auth screen redesigns
- Dashboard, requests, chat, and listing screens
- Reviews, compare, profile, filter sheet polish
- Property detail image aspect-ratio fix

### Phase 1 — completed

- `sanitizeSearchTerm()` for safer search input
- `AuthSession` helpers to avoid `currentUser!` crashes
- MIME-aware sanitized image uploads
- Supabase URL/publishable key via `--dart-define`
- `publishableKey` naming aligned with current Supabase Flutter API

### Phase 2 — completed

- Pagination / infinite scroll
- Server-side `PropertyFilter.sortBy`
- Featured carousel fallback to newest available listings
- Password visibility toggles
- Shared form validators
- Global error boundary
- Async-context/`mounted` lint fixes

### Phase 3 — completed

- Injectable services + Riverpod DI
- Home pull-to-refresh
- Deep-link retry on property detail
- Indian currency formatting (`formatINR`)
- Password strength meter
- Full mounted/async audit
- Semantics and accessibility pass
- Compare selection persistence via `shared_preferences`

### Navigation/landing work — completed

- Branded public landing page using `assets/images/logo.jpg`
- `/` is public; old home moved to `/home`
- Browser Back now syncs with page-level GoRouter navigation
- `context.go()` used for page-level navigation
- Gallery moved from `Navigator.push` to `/properties/:id/gallery`
- Sign-up no longer calls `Navigator.pop()` after auth; uses `context.go(destination)`
- Home logout closes the drawer before `signOut()`

### Dead-page bug — fixed

**Symptom:** one tap (notably Home “Buy”) made every other button stop working.

**Root cause:** tapping Buy swapped the carousel to `PropertyListSkeleton`, a `ListView` inside the home screen’s `SingleChildScrollView` with unbounded height. Flutter threw:

```text
Vertical viewport was given unbounded height.
```

This produced 38 layout exceptions in the regression test and broke hit testing.

**Fixes:**

- `lib/widgets/common/app_skeleton.dart` — `PropertyListSkeleton` uses `shrinkWrap: true`
- `lib/screens/home_screen.dart` — tab tap derives listing type from tapped index via `_listingTypeFor(int index)`
- `test/home_navigation_test.dart` — taps Buy → Rent → See all and asserts routing stays responsive

### Phase 4 — in progress

Completed:

- Server-authoritative admin dashboard RPCs and RLS migration
- Typed `AdminService` models and moderation methods
- `/admin` and `/admin/reports` routes
- `AdminGuard` UX gating
- Drawer admin link gating by `profile.isAdmin`
- Admin overview screen with stats/breakdowns
- Report queue with dismiss/delete actions
- Admin widget/service tests
- Demo catalog seed

Remaining / future work:

- Verify dismiss/delete against the existing temporary report row
- Enable leaked-password protection (currently disabled)
- Manual pass: Buy → Rent → See all, landing “Get started”, gallery browser Back, logout/drawer
- Consider shrinking the large info-level analyze list
- README is still the default Flutter template; could be replaced with real project docs

Skipped:

- “Real-time chat” roadmap item — chat already uses Supabase streams.

---

## 6. Detailed chronological change record

### 6.1 Foundation

- Added `assets/images/logo.jpg` as the brand mark.
- Added Plus Jakarta Sans font files and declared them in `pubspec.yaml`.
- Created theme files:
  - `lib/theme/app_colors.dart`
  - `lib/theme/app_spacing.dart`
  - `lib/theme/app_typography.dart`
  - `lib/theme/app_theme.dart`
- Added shared design-system widgets under `lib/widgets/common/`.
- Added models:
  - `lib/models/property.dart`
  - `lib/models/profile.dart`
  - `lib/models/property_filter.dart`
- Added formatting helper `lib/utils/currency_format.dart`.

### 6.2 Supabase / data layer

- Added baseline schema migration with all marketplace tables and RLS policies.
- Created `storage` bucket setup notes for `property-images`.
- Converted static service APIs to injectable instances.
- Added `lib/providers/service_providers.dart` and provider files for:
  - favorites
  - inbox/messages
  - reviews
  - maintenance
  - rental requests
  - property search
  - owner dashboard
  - compare
  - profile
  - admin reports
- Added `lib/services/auth_session.dart`.
- Added `lib/services/admin_service.dart`.
- Added admin dashboard SQL migration.
- Added seed catalog SQL migration.
- Promoted `dexhorox@gmail.com` to admin via `public.profiles.is_admin`.

### 6.3 Routing / navigation

- Added `lib/router/app_router.dart` with GoRouter.
- Added auth-aware redirects and `from` query parameter.
- Added public landing route `/`.
- Moved old home to `/home`.
- Added all app routes listed in section 3.3.
- Added URL-backed full-screen gallery route.
- Replaced page-level `Navigator.push()` calls with `context.go()`.
- `Navigator.pop()` remains only for dialogs/bottom sheets/overlays.

### 6.4 Screens

Implemented or substantially redesigned:

- `landing_screen.dart` — branded public entry page with CTAs
- `home_screen.dart` — featured carousels, tabs, pull-to-refresh, admin drawer link, logout fix
- `property_list_screen.dart` — search/filter/sort/infinite scroll
- `property_detail_screen.dart` — gallery, reviews, contact/request flows
- `full_screen_gallery.dart` — URL-backed gallery with `PopScope`
- `auth_screens.dart` — login/signup redesign, validators, password toggle/strength
- `add_property_screen.dart` — MIME-aware upload flow
- `profile_screen.dart`
- `favorites_screen.dart`
- `compare_screen.dart`
- `inbox_screen.dart`
- `chat_screen.dart`
- `incoming_requests_screen.dart`
- `my_requests_screen.dart`
- `owner_dashboard_screen.dart`
- `admin_dashboard_screen.dart`
- `admin_reports_screen.dart`

### 6.5 States, accessibility, responsiveness

- Added consistent loading, skeleton, empty, error, and snack components.
- Added `Semantics` labels to key interactive widgets.
- Added responsive breakpoints for mobile/web/tablet layouts.
- Fixed property-card overflow and detail-image aspect ratio.
- Added compare persistence and capped compare basket at three.

### 6.6 Security hardening

- Added `sanitizeSearchTerm()`.
- Added MIME-aware upload sanitization in `ImageService`.
- Added `AuthSession` to avoid null-session crashes.
- Added global error boundary.
- Added server-authoritative admin RPCs.
- Blocked self-promotion profile updates.
- Revoked direct execution of `handle_new_user()` from client roles.
- Left leaked-password protection disabled as remaining work.

### 6.7 Testing / CI

Test files:

```text
test/admin_dashboard_test.dart
test/admin_service_test.dart
test/compare_provider_test.dart
test/components_test.dart
test/currency_format_test.dart
test/home_navigation_test.dart
test/landing_screen_test.dart
test/models_test.dart
test/services_test.dart
test/theme_smoke_test.dart
test/widget_test.dart
```

CI (`.github/workflows/ci.yml`) runs on push/PR to `main`/`master`:

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build web --release
```

`driver_main.dart` exists, but the Flutter driver extension is not enabled in the running app.

### 6.8 Seed catalog

- Verified 29 Unsplash photo URLs returned HTTP 200 before seeding.
- Added 24 curated listings across rent/buy/commercial and 7 cities.
- Fixed a seed bug: `min(uuid)` does not exist in Postgres; replaced with `(array_agg(id))[1]`.
- Applied and recorded the migration.
- Verified via REST that properties are publicly readable.

### 6.9 Phone vs PC web-browser loading

Investigation result:

- `ss -ltnp` showed the server listening on `0.0.0.0:5555`.
- `curl http://192.168.190.128:5555/` returned HTTP 200 from the machine.
- No `ufw`/`iptables` present locally.
- Phone loading forever is therefore a reachability problem, not an app crash.

Explanation:

- `0.0.0.0` means “all interfaces inside this machine/VM”, not “public internet”.
- A phone opening `localhost:5555` points to the phone itself.
- The Linux IP `192.168.190.128` looks like a VMware NAT guest; phones generally cannot open NAT guest addresses directly.

Options:

```sh
# USB option — no Wi-Fi needed
/home/zero/Android/Sdk/platform-tools/adb reverse tcp:5555 tcp:5555
# then on phone: http://localhost:5555
```

Or:

- put phone on same Wi‑Fi,
- switch VM adapter to **Bridged**,
- use the new LAN IP: `http://<ip>:5555`,
- or build release for faster phone loads:

```sh
flutter build web --release
cd build/web
python3 -m http.server 5555 --bind 0.0.0.0
```

### 6.10 Android SDK / Droidkit

`droidkit doctor` showed:

- Android SDK installed at `/home/zero/Android/Sdk`
- JDK 21 available via Droidkit
- Command-line tools 22.0
- Platform tools / adb 37.0.3
- Android platform 36
- Build tools 37.0.0
- Licenses accepted
- Flutter uses this SDK and JDK

Warnings:

- `ANDROID_HOME is not set` → fix with `droidkit env --persist`, then open a new terminal. Flutter already finds the SDK via config, so this is not blocking.
- Emulator not installed → only needed for a virtual device; not needed for a physical phone or web.

`flutter doctor -v` confirms the Android toolchain is valid. `flutter devices` currently shows only Linux; no phone/emulator is attached.

---

## 7. Verification baseline

Last full verification before this `PLAN.md`:

```text
dart format lib test        OK
flutter analyze             0 errors, 60 infos
flutter test                34/34 passed
hot reload                  succeeded
hot restart                 succeeded
runtime errors              none
```

Supabase verification:

```text
profiles   5
admins     2
properties 50
reports    1
```

REST read-back confirmed public property reads with images.

---

## 8. Known issues / cautions

1. **Dead-page regression risk** — never remove `shrinkWrap: true` from `PropertyListSkeleton`.
2. **Gallery history** — keep the gallery as a GoRoute; do not go back to `Navigator.push` for pages.
3. **Admin authorization** — never move trust into the client. `AdminGuard` is UX only.
4. **Leaked-password protection** — still disabled; enable before treating security work as fully complete.
5. **Report moderation** — one real-looking report exists; use it only with user permission.
6. **Phone web loading** — usually network reachability, not Flutter. Use `adb reverse` or bridged networking.
7. **Analyze infos** — 60 info-level lints remain; CI allows them via `--no-fatal-infos`.
8. **README** — still default Flutter template; this `PLAN.md` is currently the real project guide.
9. **Session URIs** — always rediscover DTD/app URIs after `flutter run` restarts.

---

## 9. Agent change log

Use this template for every change:

```markdown
### YYYY-MM-DD — <agent/session name>

- **Request:** <what the user asked>
- **Files changed:** <paths>
- **Changes:**
  - <bullet>
- **Verification:**
  - `dart format lib test`: <result>
  - `flutter analyze`: <result>
  - `flutter test`: <result>
  - hot reload / hot restart: <result>
  - runtime errors: <result>
- **Follow-ups:** <remaining work or none>
```

### 2026-11-29 — Initial consolidation

- **Request:** Complete and polish the Flutter property-rentals marketplace; fix the dead-page bug; populate the catalog; make `Dexhorox@gmail.com` admin; document the full workflow for future agents.
- **Files changed:** `lib/**`, `test/**`, `supabase/migrations/**`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `assets/**`, `.github/workflows/ci.yml`, `driver_main.dart`, and this `PLAN.md`.
- **Changes:**
  - Built the Material 3 design system and Plus Jakarta Sans theme.
  - Added GoRouter navigation with public landing page and auth redirects.
  - Added Riverpod providers and injectable Supabase services.
  - Completed UI redesigns across all major screens.
  - Added pagination, sorting, featured fallback, pull-to-refresh, deep-link retry, currency formatting, password strength, compare persistence, and accessibility semantics.
  - Fixed the dead-page bug caused by unbounded skeleton `ListView`.
  - Replaced page-level Navigator pushes with declarative GoRouter navigation.
  - Added server-authoritative admin dashboard RPCs, guard, dashboard, and reports queue.
  - Added idempotent seed catalog with 50 listings across rent/buy/commercial.
  - Promoted `dexhorox@gmail.com` to admin.
  - Diagnosed phone web-browser loading as a network reachability issue.
  - Reconnected DTD after the latest `flutter run`.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze`: 0 errors, 60 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** Verify report dismiss/delete, enable leaked-password protection, manual mobile/web interaction pass, replace template README if desired.

---

## 10. Quick command reference

```sh
# Format / analyze / test
cd /home/zero/rental-app
dart format lib test
flutter analyze
flutter test

# Web dev server
flutter run -d web-server --web-port 5555 --web-hostname 0.0.0.0

# Release web build
flutter build web --release
cd build/web
python3 -m http.server 5555 --bind 0.0.0.0

# Devices / SDK
flutter devices
flutter emulators
/home/zero/Android/Sdk/platform-tools/adb devices -l
droidkit doctor
droidkit env --persist    # then open a new terminal

# USB reverse for phone browser
/home/zero/Android/Sdk/platform-tools/adb reverse tcp:5555 tcp:5555
# phone URL: http://localhost:5555
```

End of file. Keep this document current.

### 2026-11-29 — Cleanup pass

- **Request:** Clean up analyzer warnings and the async `BuildContext` use flagged during verification.
- **Files changed:** `lib/screens/full_screen_gallery.dart`, `lib/screens/landing_screen.dart`, `lib/screens/auth_screens.dart`.
- **Changes:**
  - Removed redundant `@override` from `_FullScreenGalleryState._close()` (not overriding anything).
  - Removed unused `_open()` helper in `LandingScreen`.
  - Guarded `GoRouterState.of(context)` in the signup flow with a `mounted` check before reading it after `await`.
- **Verification:**
  - `dart format lib test`: OK (0 changed)
  - `flutter analyze`: 0 warnings, 57 infos (CI `--no-fatal-infos` passes)
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** Remaining cosmetic infos (Flutter 3.50 `material.dart` deprecation migration), leaked-password protection, report moderation test, README replacement.

### 2026-11-29 — Back buttons added

- **Request:** Add missing back buttons to most screens.
- **Files changed:** `lib/widgets/common/app_back_button.dart`, `lib/screens/*.dart` (favorites, inbox, my_requests, incoming_requests, add_property, chat, owner_dashboard, admin_dashboard, profile, compare, property_list, property_detail, auth_screens), `lib/router/app_router.dart` (property loader).
- **Changes:**
  - Added reusable `AppBackButton` widget that navigates via `context.go()` to a sensible parent (default `/home`).
  - Added `leading` back buttons to AppBars across content screens, including SliverAppBar on property detail and the deep-link loader.
  - Mapped contextual parents (chat → inbox, incoming requests → owner, signup → login, property loader → properties list).
- **Verification:**
  - `dart format lib test`: OK (1 changed)
  - `flutter analyze --no-fatal-infos`: 0 warnings, 58 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None for this task.

### 2026-11-29 — Property detail contact details

- **Request:** Replace the non-working "Call Owner" button with "Contact Details".
- **Files changed:** `lib/screens/property_detail_screen.dart`.
- **Changes:**
  - Replaced `_callOwner()` (tel: launch) with `_showContactDetails()`, which fetches the owner's `full_name` and `phone` and shows them in a dialog with a Copy action.
  - Updated the button label to "Contact Details" and icon to `contact_phone_outlined`.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 58 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.

### 2026-11-29 — Favorites and compare discoverability

- **Request:** Favorites and compare features existed but were hard to discover.
- **Files changed:** `lib/screens/home_screen.dart`.
- **Changes:**
  - Added "My Favorites" and "Compare Properties" entries to the home drawer.
  - Compare remains selectable via long-press on listings in the property list; the drawer entry opens the compare view (empty state explains how to select).
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.

### 2026-11-29 — Password reset flow fix

- **Request:** Reset password email link pointed at port 3000 and did not reset the password.
- **Files changed:** `lib/screens/auth_screens.dart`, `lib/screens/reset_password_screen.dart`, `lib/router/app_router.dart`, `lib/providers/password_recovery.dart`.
- **Changes:**
  - `resetPasswordForEmail` now passes `redirectTo` = current web origin (instead of relying on the default Site URL).
  - Added a `/reset-password` screen that calls `updateUser` with the new password.
  - Router redirects to `/reset-password` when Supabase emits a `passwordRecovery` auth event.
- **Required manual step (Supabase dashboard):** Authentication → URL Configuration → set Site URL to the app origin (e.g. `http://localhost:5555`) and add the same origin (plus `/**`) to Redirect URLs. Otherwise Supabase rejects the redirectTo and falls back to port 3000.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 69 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** Apply the Supabase dashboard URL configuration above.

### 2026-11-29 — Contact details copy fix

- **Request:** The "Copy" button did not copy the phone number on the clipboard.
- **Files changed:** `lib/screens/property_detail_screen.dart`.
- **Changes:**
  - Made the phone number a `SelectableText` so it can be copied manually even when the Clipboard API is unavailable (e.g. non-secure web contexts).
  - Wrapped `Clipboard.setData` in try/catch and added a fallback snack message.
  - Clipboard write now completes (awaited) before showing the success message.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 58 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** If copy still fails on a specific browser, it is likely a browser/secure-context Clipboard permission issue; the selectable text remains as fallback.

### 2026-11-29 — Clipboard fallback for non-secure web

- **Request:** "Copy" button reported "Could not copy; select the number manually".
- **Files changed:** `lib/utils/clipboard_copy_stub.dart`, `lib/utils/clipboard_copy_web.dart`, `lib/screens/property_detail_screen.dart`.
- **Changes:**
  - Added a web fallback using `document.execCommand('copy')` via a temporary textarea, used when `Clipboard.setData` throws (non-secure HTTP contexts).
  - Contact-details Copy button now tries the modern Clipboard API first, then the legacy fallback.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 64 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Compare selection + compare screen refresh

- **Request:** Modernize hold-to-select compare and improve compare screen (small/basic, minimized pics).
- **Files changed:** `lib/widgets/property_card.dart`, `lib/screens/compare_screen.dart`.
- **Changes:**
  - Added a compare toggle button (checkbox) on each property card, replacing reliance on long-press.
  - Enlarged comparison photos to 150x110 and added rows for property type, pincode, availability, and amenities.
  - Updated empty state guidance.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Favorited listings prioritized

- **Request:** Favorited properties should rank above others in the same category (featured buy/rent/commercial and property lists).
- **Files changed:** `lib/providers/property_search_providers.dart`.
- **Changes:**
  - Property list pages and the home featured carousel now sort results so the current user's favourited listings come first, while preserving the existing sort within each group.
  - Gracefully handles signed-out users (no favorites).
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Fix stale favorite/review state across navigation

- **Request:** Favoriting a property in one category showed it favorited on the next property at the same index; reviews from one property appeared on another until refresh.
- **Files changed:** `lib/widgets/property_card.dart`, `lib/screens/property_detail_screen.dart`, `lib/widgets/reviews_section.dart`.
- **Changes:**
  - Added `didUpdateWidget` to reset/reload favorite state when the card's property changes.
  - Reset favorite state and page index when `PropertyDetailScreen` receives a different property.
  - Reload reviews when `ReviewsSection.propertyId` changes.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Live reordering when favoriting

- **Request:** Favoriting a property should immediately move it ahead of non-favorited ones when returning to the category page.
- **Files changed:** `lib/widgets/property_card.dart`, `lib/screens/property_detail_screen.dart`, `lib/screens/property_list_screen.dart`, `lib/screens/home_screen.dart`.
- **Changes:**
  - Toggling favorite invalidates `favoritesProvider`.
  - Property list and home featured carousel listen for favorite changes and invalidate their providers, triggering a reorder.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 72 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Property card image hover carousel

- **Request:** Hovering over a property card should rotate its images in a loop.
- **Files changed:** `lib/widgets/property_card.dart`.
- **Changes:**
  - Wrapped the card in a MouseRegion that starts a periodic timer on hover, cycling through the listing's images every 900ms.
  - Resets to the first image when the pointer leaves.
  - Timer is cancelled on dispose.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Search submit button

- **Request:** Add a browse/search button next to the search field instead of relying on Enter.
- **Files changed:** `lib/screens/property_list_screen.dart`.
- **Changes:**
  - Extracted search submission into `_submitSearch()`.
  - Added a search IconButton in the app bar that triggers the same search.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Home page Browse button

- **Request:** Add a bigger Browse button alongside the home search field.
- **Files changed:** `lib/screens/home_screen.dart`.
- **Changes:**
  - Wrapped the search TextField in a Row with a FilledButton ("Browse") that submits the current query and navigates to the property list.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Register without reusing existing session

- **Request:** Add a register flow on the landing page that does not log into an already existing account.
- **Files changed:** `lib/screens/landing_screen.dart`.
- **Changes:**
  - "Get started"/"Join" now signs out any current session before navigating to signup, ensuring a fresh account is created.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Maintenance restricted to current tenants

- **Request:** Only people currently renting a property can request maintenance; no maintenance for buy/commercial listings.
- **Files changed:** `lib/services/maintenance_service.dart`, `lib/screens/property_detail_screen.dart`, `supabase/migrations/` (new migration `maintenance_requests_tenant_only`).
- **Changes:**
  - Added `MaintenanceService.isTenant()` checking for an approved rental request on a rent listing.
  - `submitRequest` now throws if the user is not a current tenant.
  - Maintenance button is hidden unless `listingType == 'rent'`.
  - Updated RLS insert policy to enforce tenant eligibility at the database level.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Profile completion prompt before browsing

- **Request:** Prompt users to complete their profile before browsing properties.
- **Files changed:** `lib/screens/property_list_screen.dart`.
- **Changes:**
  - Shows a dialog when a signed-in user's profile is missing name or phone.
  - Offers "Later" or "Complete profile" (navigates to /profile).
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - app served: HTTP 200 (DTD unavailable for this background run)
  - runtime errors: not checked (DTD unavailable)
- **Follow-ups:** None.


### 2026-11-29 — Registration requires explicit login

- **Request:** After registering, send the user to the login screen instead of auto-logging them in.
- **Files changed:** `lib/screens/auth_screens.dart`.
- **Changes:**
  - On successful signup with a session, the session is signed out and the user is redirected to `/login` with a "please sign in" message.
  - Supabase continues to persist the session after an explicit login.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 70 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Friendlier error messaging

- **Request:** Temp/unsupported emails and non-tenant maintenance attempts showed hard errors; make them informational messages.
- **Files changed:** `lib/screens/auth_screens.dart`, `lib/screens/property_detail_screen.dart`.
- **Changes:**
  - Signup maps invalid/unsupported/domain-related Auth errors to "This email is not supported. Please use a different email address." shown as an info snack.
  - Maintenance-not-tenant failure is shown as an info snack instead of an error.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 71 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** If Supabase returns a different message for disposable domains, adjust the keyword match.


### 2026-11-29 — Friendlier signup email errors

- **Request:** Signup with temp/unsupported emails surfaced "unexpected error error sending mail".
- **Files changed:** `lib/screens/auth_screens.dart`.
- **Changes:**
  - Mapped mail/SMTP sending failures to an info message: "Could not send the confirmation email. Please try again later or use a different email address."
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 72 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** If email delivery keeps failing, configure custom SMTP in Supabase (Project Settings -> Auth -> SMTP) or disable email confirmation for testing.


### 2026-11-29 — Existing-account signup message

- **Request:** Registering with an already-existing email showed an error; make it a friendly message.
- **Files changed:** `lib/screens/auth_screens.dart`.
- **Changes:**
  - Signup errors mentioning "already"/"registered" now show: "An account with this email already exists. Please sign in instead."
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 73 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** None.


### 2026-11-29 — Signup email failure messaging

- **Request:** Registering with an existing email surfaced "unexpected failure sending mail".
- **Files changed:** `lib/screens/auth_screens.dart`.
- **Changes:**
  - Mail/SMTP sending failures now show: "Could not send the confirmation email. The address may already be registered or not supported. Please try signing in or use a different email."
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 73 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** Consider disabling email confirmation in Supabase for testing, or configuring custom SMTP.


### 2026-11-29 — Web load performance

- **Request:** App loads too slowly on phone browser.
- **Files changed:** `pubspec.yaml` (removed unused deps).
- **Changes:**
  - Removed unused runtime/build dependencies (get_it, freezed, json_serializable, riverpod_generator, build_runner, etc.).
  - Documented release-build + compressed-serving workflow for phone testing.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 73 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: succeeded
  - runtime errors: none
- **Follow-ups:** Use a release build + gzip/brotli server for phone testing; see quick reference.


### 2026-11-29 — Maintenance message cleanup

- **Request:** Remove "Exception:" prefix from the non-tenant maintenance message.
- **Files changed:** `lib/services/maintenance_service.dart`.
- **Changes:**
  - Added `MaintenanceNotAllowed` exception whose `toString()` returns the plain message.
  - `submitRequest` now throws `MaintenanceNotAllowed` instead of `Exception`.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 73 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: skipped (no running app)
  - runtime errors: not checked
- **Follow-ups:** None.


### 2026-11-29 — Balanced property catalog

- **Request:** Populate app with more properties to balance categories.
- **Files changed:** `supabase/migrations/` (new migrations `seed2_rent_chunk`, `seed2_buy_commercial_chunk`).
- **Changes:**
  - Added 3 rent, 15 buy, 15 commercial listings (33 total), all with 3+ images, descriptions, amenities.
  - Catalog now: 30 rent, 25 buy, 25 commercial (80 total).
- **Verification:**
  - Counts verified via SQL.
  - All listings have >=3 images.
- **Follow-ups:** None.


### 2026-11-30 — App name and icon

- **Request:** Use logo as app icon and rename app to "Rental Hub".
- **Files changed:** `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `web/index.html`, generated mipmap icons.
- **Changes:**
  - Added flutter_launcher_icons config using assets/images/logo.jpg.
  - Generated Android launcher icons (adaptive + legacy).
  - Set Android label and web title to "Rental Hub".
- **Verification:**
  - `flutter build apk --release`: succeeded (58.9MB).
- **Follow-ups:** None.


### 2026-11-30 — Fix redirect loop after password recovery

- **Request:** Logout on the deployed site caused "redirect loop detected" between /home, /reset-password, and /login.
- **Files changed:** `lib/router/app_router.dart`.
- **Changes:**
  - Clear `passwordRecoveryMode` when the user is signed out, so a stale recovery flag can't trap a logged-out user.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze --no-fatal-infos`: 0 warnings, 73 infos
  - `flutter test`: 34/34 passed
  - hot reload / hot restart: skipped (no running app)
  - runtime errors: not checked
- **Follow-ups:** None.

### 2026-11-30 — Bug scan fixes (code + Supabase)

- **Request:** Scan repo for bugs/errors and fix them in batches.
- **Files changed:** `lib/services/favorite_service.dart`, `lib/services/message_service.dart`, `lib/services/admin_service.dart`, `lib/screens/compare_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `lib/screens/profile_screen.dart`, Supabase migrations (`fix_rls_initplan_and_fk_indexes`, `consolidate_properties_select_policies`), `PLAN.md`.
- **Changes:**
  - Hardened favorite, message, admin service casts against null.
  - Guarded `price_per_month` casts in compare and owner dashboard.
  - Fixed profile screen hang on provider error.
  - Applied DB migration for RLS initplan fixes, FK indexes, unused index removal, and consolidated properties SELECT policies.
- **Verification:**
  - `dart format lib test`: OK
  - `flutter analyze`: 0 errors, 73 infos
  - `flutter test`: 34/34 passed
  - Supabase advisors: security/performance improved (leaked password protection remains manual)
- **Follow-ups:** Enable leaked-password protection in Supabase Auth settings.
