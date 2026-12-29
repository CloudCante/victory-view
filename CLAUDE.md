# Victory View development rules

These rules apply to every automated or human contribution, including Android, iOS and shared Flutter work. Read README.md, CONTRIBUTING.md and relevant docs before changing an area.

## 1. Branching and collaboration

- `main` is the stable release branch. Never develop directly on main.
- `staging` is the integration branch. Do not develop features directly on staging.
- Before editing, inspect the current branch and working tree. Start feature, fix or refactor branches from the latest staging. Preserve any existing uncommitted work; do not silently discard or switch away from it.
- Use concise branch names such as `feature/ios-live-activities`, `fix/android-notification-stop` or `refactor/ticket-editor`.
- Open pull requests against staging. Releases use a separate reviewed pull request from staging into main. Do not merge feature branches into main.
- Do not force-push, reset someone else's work, or push/merge without the owner's instruction. If staging is not available locally, fetch it from origin. If it does not exist yet, coordinate its initial creation with the owner.
- Keep each change focused. Coordinate any change to the shared platform contract, data schema or dependencies with both platform developers.

## 2. Code size and responsibility

- Every function and class must have one clear responsibility. Use descriptive names that state what the code actually does.
- Aim for functions of 10–30 lines. New or materially rewritten handwritten functions must be at most 60 nonblank, noncomment lines. Extract meaningful helpers before reaching this limit. This includes Dart methods and widget build methods, Kotlin methods, and Swift functions.
- Keep new handwritten source files under about 250 lines. Split growing files by responsibility before adding unrelated behavior. Do not hide a large function in a giant closure, giant initializer, deeply nested expression, or arbitrary helper that simply moves the same complexity elsewhere.
- Separate complex Flutter widget sections into named widgets. Keep state orchestration, rendering, validation, network requests, parsing, persistence and notification formatting in their appropriate owners.
- Prefer early returns, small typed models, immutable values where practical and explicit errors. Avoid deeply nested control flow, generic utility dumping grounds, huge switches, god objects, and repeated code.
- Avoid unnecessary abstraction. Introduce an interface when it establishes a real boundary or supports a second implementation. Do not create layers or folders that have no responsibilities.
- For existing oversized code, improve the touched area when it is part of the requested change. Track unrelated debt separately; do not rewrite the project to satisfy a line count. Generated files are excluded from the size rules.

## 3. Folder boundaries

| Location | Responsibility |
| --- | --- |
| lib/domain/ | Pure Dart domain models, statistic definitions, comparisons and tracking rules |
| lib/data/ | Data-provider clients, JSON translators, caching and persistence |
| lib/features/ | Screens, feature-specific widgets and controllers |
| lib/platform/ | Shared native integration contracts and bridges |
| lib/main.dart | Application entry point and wiring |
| android/ | Android Kotlin services, notification rendering and manifest configuration |
| ios/ | Swift native services, ActivityKit and WidgetKit extension |
| test/ | Deterministic unit and widget tests, grouped by the code under test as it grows |
| docs/ | Architecture, integration contracts, provider research and limitations |
| tool/ | Development-only diagnostics and scripts |

Keep existing files in their current appropriate locations. As a feature grows, add a subfolder named after it (e.g. `lib/features/tickets/`). As a data provider grows, group its client and parsers in a named provider folder. Move related files together with imports and tests in the same refactor. No giant catch-all folders or files named helpers, utils or manager unless the contents have a cohesive, documented responsibility.

Domain code cannot import Flutter, provider-specific JSON, native bridges or persistence. UI code cannot parse ESPN JSON, perform direct HTTP requests, implement scoring rules or duplicate platform logic. The data layer translates external data into typed domain objects. Shared UI and tracking use the platform contract instead of directly invoking Samsung or Apple APIs.

## 4. Platform ownership

- Flutter/Dart is shared across Android and iOS. Implement common logic once.
- Kotlin owns Android notification delivery and Now Bar rendering. Preserve the tested official API approach.
- Swift owns iOS ActivityKit/WidgetKit integration. See docs/platform.md for the versioned channel contract.
- Keep native code small. Do not duplicate network, ticket, comparison or persistence logic in native code without a documented platform requirement and coordinated design.
- Do not make Android changes as a side effect of an iOS task, or vice versa, unless needed for a coordinated shared change.
- Respect platform constraints. Do not claim background refresh, Now Bar promotion or Live Activities support without real device evidence. A successful build is not a device test.

## 5. Data integrity and security

- Group requests by game, not by ticket or player. Do not introduce unnecessary polling.
- Use stable provider identifiers and inspect actual response fields. Missing data stays missing, real zero stays zero; live conditions are provisional until the game ends.
- Keep Victory View local-first and read-only. Do not add sportsbook access, wagers, odds recommendations, accounts, OCR or paid infrastructure without an explicit product decision.
- Never commit signing files, keys, tokens, personal ticket data, raw feed dumps or generated build output. Do not add credentials or machine-specific paths to shared config.
- Do not add a dependency without explaining why the existing stack cannot reasonably handle the task. Do not change provider contracts based on guesses.

## 6. Validation before handoff

- Format touched code and run `flutter analyze` and `flutter test`. Add focused tests for new logic and regressions.
- Use sanitized, deterministic fixtures for tests. Verify a new provider field with a real response separately.
- Build the affected target: Android APK on Android work, iOS target on macOS for Swift work. Report when a platform could not be tested. Get owner permission before installing on connected devices.
- Review the diff against staging. Report changes, test/build results, remaining limitations, and shared contract changes.
- Keep documentation consistent with behavior. Do not declare unfinished or unverified functionality complete.
