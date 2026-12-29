# Contributing to Victory View

Read [CLAUDE.md](CLAUDE.md) for the mandatory engineering, organization and branch rules.

Main is the stable release branch. Staging is the integration branch. All feature, fix and refactor branches start from staging and open pull requests against staging. Only reviewed releases merge staging into main.

For a new task, after checking for uncommitted work:

```bash
git fetch origin
git switch staging
git pull --ff-only origin staging
git switch -c feature/your-feature
```

Keep changes small enough to review independently. Coordinate shared model or platform-channel changes before merging.

## Responsibilities

- Shared Flutter: domain, ticket entry, storage, ESPN data, and tracking.
- Android: native notification and Now Bar integration.
- iOS: native ActivityKit / WidgetKit integration. Start with docs/platform.md.
- Keep the platform-independent UI and engine reusable on both phones.

Prefer small functions, descriptive names, and feature-oriented folders. Keep provider JSON and platform-specific code out of widgets. Use actual feed responses to verify any new statistic, and use sanitized fixtures for tests. Do not equate missing statistics with zero or provisional results with final outcomes.

Run flutter analyze and flutter test before requesting review. Android changes also need an APK build; iOS changes need an Xcode build and signing on a Mac. Document platform limitations and hardware results.

Never commit API keys, signing credentials, personal ticket data, raw feed captures, or generated binaries. Check files staged for commit before pushing. No license for third-party sports data is implied by this repository. The project owners should agree on code licensing and distribution before accepting contributions beyond the team.
