# Contributing

Thanks for helping with TrueNAS Mobile. Bug reports, feature ideas,
translations and pull requests are all welcome. By contributing you agree
that your work is released under the [MIT licence](LICENSE).

## Reporting bugs and asking for features

Use the [issue templates](https://github.com/ADRIAN3003/truenas-mobile/issues/new/choose).
For a bug, include the app version, your phone and OS, your TrueNAS version
and what you did. Whether the NAS sits behind a reverse proxy matters too.
Never paste passwords, API keys or tokens.

## Setting up

You need Flutter **3.47.7** (the version pinned in
[`.github/workflows`](.github/workflows)).

```sh
flutter pub get
flutter run                  # iOS, or add --flavor github on Android
```

Android has a `github` and a `play` flavor (the Google Play one has no
self-updater); every Android build and run needs `--flavor`. See
[docs/GOOGLE_PLAY.md](docs/GOOGLE_PLAY.md).

You can sign in to any TrueNAS 25.04 or newer server. Most tests run against a
fake middleware (`test/support/fake_truenas_server.dart`), so you do not need
a NAS to work on the app.

## Before you open a pull request

Run what CI runs:

```sh
dart format lib test        # CI fails on unformatted code
flutter analyze
flutter test
```

Then:

- Keep the change focused. One fix or feature per pull request.
- Add or update tests. Extend the fake server rather than mocking.
- Every user-facing string goes in both `lib/l10n/app_en.arb` and
  `lib/l10n/app_hu.arb`. The generated code in `lib/l10n/generated` is
  committed, so run `flutter gen-l10n` and include it.
- If the UI changed, update the README screenshots with
  `SCREENSHOTS=1 flutter test test/screenshots --update-goldens`, and put
  before and after images in the pull request.
- Name the branch after what it does, in kebab-case, for example
  `shell-reverse-proxy`.
- Fill in the [pull request template](.github/pull_request_template.md),
  including which TrueNAS version you tested against.

## Project layout and conventions

[`AGENTS.md`](AGENTS.md) is the working guide for the codebase. It covers the
folder layout, the TrueNAS API quirks and the UI conventions, and it is worth
reading before a larger change. The main points:

- `lib/core/api/` talks JSON-RPC over the WebSocket at `/api/<version>` and
  has no Flutter imports. Gate features on `core.get_methods`, not on version
  strings, so one build works from 25.04 to the latest release.
- Do not assume the NAS's own port or paths. Many people run it behind a
  reverse proxy on 443.
- Screens live in `lib/features/<area>/`. Shared building blocks are in
  `lib/shared/`. Use the adaptive widgets there (`AppDialog`, `AppSwitch`,
  `AppRefreshIndicator` and so on) instead of the bare Material ones.
- On iOS the chrome is `liquid_glass_widgets`. Read
  `.claude/skills/liquid-glass-widgets/SKILL.md` before touching it.

## Translations

The app ships in English (the base) and Hungarian. All UI text lives in the ARB
files under [`lib/l10n/`](lib/l10n/), with `app_en.arb` as the template. To add
a language:

1. Copy `lib/l10n/app_en.arb` to `app_<locale>.arb` (for example `app_de.arb`),
   set `"@@locale"` and translate the values.
2. Add the locale to `CFBundleLocalizations` in `ios/Runner/Info.plist` and to
   `android/app/src/main/res/xml/locales_config.xml`, so the phone's per-app
   language page knows about it.
3. Run `flutter gen-l10n`.

## Screenshots and store graphics

The screenshots are rendered from the test suite's fake server:

```sh
SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

This writes [`docs/screenshots/`](docs/screenshots/), including the
`overview.png` shown in the README, and the Google Play phone screenshots in
[`docs/play-store/`](docs/play-store/). The Play icon and feature graphic come
from:

```sh
python3 tools/make-play-graphics.py --icon path/to/app-icon-1024.png
```

## Releases

Bump `version:` in `pubspec.yaml`, then push a tag such as `v0.3.0`. The release
workflow builds the APKs, the Google Play bundle and an unsigned IPA and
attaches them to a GitHub Release. See [docs/GOOGLE_PLAY.md](docs/GOOGLE_PLAY.md)
and [docs/APP_STORE.md](docs/APP_STORE.md) for the stores.

Android releases are signed with these repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 < upload-keystore.jks \| tr -d '\n'` |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password |
| `ANDROID_STORE_PASSWORD` | keystore password |

[`tools/make-android-keystore.sh`](tools/make-android-keystore.sh) makes the key
and prints the four values. Keep the key file safe. Without the secrets every
build gets a new debug key, and Android will not install one release over
another; users then have to uninstall first, which removes their saved servers.

## AI-assisted contributions

Most of this project was written with an AI assistant, and AI-assisted pull
requests are fine. You are still responsible for what you submit: read it,
run it and test it on a device or against the fake server before asking
anyone to review it.

## Security

Please do not open a public issue for a security problem. Contact the
maintainer privately through their [GitHub profile](https://github.com/ADRIAN3003)
instead.
