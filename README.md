# MessageKit (AlanBot chat fork)

A private, stripped-down fork of [MessageKit](https://github.com/MessageKit/MessageKit) used by AlanBotUI in WeatherFall. It is maintained as our own framework: upstream is not merged, and upstream fixes are hand-picked if ever needed.

- **Home:** branch `alanbot-chat` of `astrotill7/MessageKit`.
- **Baseline:** upstream commit `fca2b98` (2025-03-25). The first commit on this branch is the local copy as found on 2026-12-12 (diffable data source support, Swift 6 language mode, iOS 16).
- **Consumer:** AlanBotUI only, through the ComicSystem package (`External/MessageKit`).
- **Depends on:** `InputBarAccessoryView`, referenced by relative path (`../InputBarAccessoryView`), so this package only builds inside that folder layout.

## Removed from upstream

- Example app, README images (`Assets`), `Documentation`, CI and tooling files (`.github`, `Dangerfile`, `Gemfile`, `Makefile`, `Scripts`, `.spi.yml`), `CHANGELOG.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`.

Later removals are added to this list as they land. Everything removed is in this branch's history.

Plan and audit (Dom's workspace, not in this repo): `dom_workspace/session_logs/12-12-2026/plans/plan-messagekit-strip-down.md` and `dom_workspace/session_logs/12-12-2026/audit-messagekit-diffable.md`.

## Build and test

```
xcodebuild test -scheme MessageKit -destination 'platform=iOS Simulator,name=<simulator>'
```

The package's own tests do not compile yet (`MessageKind` is not `Sendable`); that is fixed when the unused message kinds are removed.

## Licence

MIT, see [LICENSE.md](LICENSE.md). Copyright (c) 2017-2022 MessageKit.
