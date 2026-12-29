# Victory View

A local NBA tracker for Android and iOS. Android 17 is the first target for lock screen tracking. iOS has a Flutter scaffold and a pending native integration.

## Project status

Early development build; NBA only. Android is the first tested platform. The iOS scaffold does not yet implement Live Activities. The ESPN feed is undocumented and live refresh latency and locked-screen reliability require hardware validation. This repository does not grant rights to ESPN data, league branding or third-party assets. Confirm provider terms and commercial rights before any public app distribution.

## Development

Use Flutter 3.50.4, Dart 3.14.4 and Android SDK 37. On the Linux workstation use `bash flutter.sh` in place of `flutter` if Flutter is outside PATH.

- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter build apk --debug --target-platform android-arm64`

The generated APK is build/app/outputs/flutter-apk/app-debug.apk. Debug signing is for local testing. The Android application ID is dev.victoryview.victory_view. No analytics, user accounts, storage server or sportsbook connections.

## Collaboration

Review [CONTRIBUTING.md](CONTRIBUTING.md) and the mandatory engineering rules in [CLAUDE.md](CLAUDE.md) before starting work. Develop on feature branches based on staging; merge reviewed features into staging and promote reviewed releases to main.

## Ownership

- lib/domain contains game state, snapshots and comparisons. Keep this pure Dart.
- lib/data owns ESPN schema translation, request sharing and serialized local JSON writes. path_provider selects the app support directory.
- lib/features handles navigation, entry and state updates. Material UI is the Flutter template package.
- lib/platform owns the shared live activity contract. See [native integration](docs/platform.md).
- android owns Samsung notification delivery. ios is reserved for the Swift implementation.
- See [coverage and data checks](docs/feeds.md) before adding sports.

## First run

Create a ticket, choose an NBA date, game, stat and subject, enter the line and add it. Repeat before saving. Edit a condition by removing it and adding its replacement. A finished game goes to History after its first successful refresh. Scheduled and live tickets stay on Active. Pull down to refresh. Stop lock screen tracking before leaving the phone unattended if the contents are private.

## Hardware checks

On the S25 Ultra start tracking a scheduled ticket, grant notification access and inspect the collapsed chip and expanded rows. Compare with the prototype both before and after face authentication. Verify changes against ESPN while play is underway, including after a minute locked and a longer unplugged test. Record the actual delay. Check that stopping removes the activity. Test offline recovery and reopen the app to verify the ticket survived.
