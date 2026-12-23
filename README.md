<p align="center">
  <img src="docs/icon/icon-1024.png" width="96" alt="TrueNAS Mobile app icon">
</p>

<h1 align="center">TrueNAS Mobile</h1>

Manage your TrueNAS servers from your phone. TrueNAS Mobile is a Flutter app
for Android and iOS that talks to the official TrueNAS middleware API
(JSON-RPC 2.0 over WebSocket) and supports TrueNAS **25.04 and newer**.

![Server list, dashboard on Android and iOS, storage, apps, and the More and data protection screens in the dark theme](docs/screenshots/overview.png)

## Features

- **Servers:** save as many TrueNAS servers as you like. Sign in with an API
  key (recommended) or a username, password and 2FA code. Self-signed
  certificates are pinned on first use. Each server can have its own
  Wake-on-LAN settings (MAC address, broadcast address and port, which the app
  can read from the running server): a power button on its card, and on the
  "can't connect" screen, wakes it with a magic packet. Wake-on-LAN has to be
  switched on in the NAS's BIOS or UEFI, and the phone must be on the same
  network (or reach a broadcast address that is forwarded). After a wake-up,
  and after restarting the NAS from the app, the server opens by itself as soon
  as it answers (it waits up to ten minutes; "Stop waiting" ends it).
- **Dashboard:** live CPU, memory (with ARC), network and pool health, plus
  system info and an alert summary. Alerts can be dismissed and restored, and new ones can be sent to the
  phone as notifications (checked in the background, off by default).
- **History:** CPU usage and temperature, network traffic per interface, disk
  temperature per disk and the ZFS cache (ARC) over the last hour, day, week
  or month, from the server's own reporting. Open it from the dashboard.
- **Jobs:** running and recent jobs with progress, and abort. Scrubs,
  replications, app and system updates, cloud and rsync tasks also show their
  progress in a card over the server screen (the close button hides it), a
  gauge ring next to the settings icon (tap it for the list) and on the lock
  screen and Dynamic Island (a Live
  Activity on iOS, a progress notification on Android, a live update on
  Android 16). There is no push server, so the lock screen only moves while
  the app is running or kept alive by the phone; when it stops hearing from the
  server it says so. Settings > General > Live job progress turns it off.
- **Home screen widgets:** pool health, CPU and memory, and active alerts for
  one server of your choice, on iOS (iOS 17 and newer) and Android. They show
  what they last saw, with the time. On iOS a widget signs in to its server
  itself each time the phone refreshes it (about every 15 minutes; the phone
  decides how often that really is, there is no push server), so it keeps
  moving while the app is closed, and when the server cannot be reached it
  keeps the old numbers and says since when. On Android the app's background
  check refreshes them. Settings > Notifications > Home screen widgets turns
  all of this off. The Activity widget (small and medium on iOS) shows how many
  apps have an update and lists the pool scrubs and cloud syncs that are
  running, with a progress bar.
- **Siri and Shortcuts (iOS 16 and newer):** actions to start, stop or restart
  an app and to run a cloud sync, in the Shortcuts app (search for TrueNAS
  Mobile) and by voice ("Restart an app in TrueNAS Mobile", then Siri asks
  which). They work without opening the app: they sign in to the server
  themselves, start the job on it and answer; the server does the rest, and the
  job shows under Jobs. Stop and Restart ask first, unless you switch "Ask
  first" off in a shortcut that runs by itself. With several servers saved the
  list names the server next to each app. The phrases are English; what Siri
  says back follows the phone's language (English or Hungarian). Settings >
  Notifications > Siri and Shortcuts turns it off. Like the widgets they need
  the Keychain group below (not in a Sideloadly install), and accounts that
  need a 2FA code cannot be used.
- **Home screen shortcuts (Android):** the Android counterpart. On an app's
  page, "Add to home screen" pins a shortcut that starts, stops or restarts it;
  in Data protection, a cloud sync's menu pins one that runs it. Tapping a
  shortcut opens the app on that server and does it (Stop and Restart still ask
  first), then says how it went. Unlike Siri it opens the app, so 2FA accounts
  and a locked app work as usual. It needs a launcher that can pin shortcuts;
  without one the entry is hidden. Android has no Quick Settings tile for it.
- **Error log:** the app keeps a log of what went wrong on the phone: errors
  it did not expect, connections and sign-ins that failed, calls the server
  refused, and failed background checks. Settings > About > Error log shows it;
  copy it or send it through the share sheet when you report a problem. It
  stays on the phone, and passwords, keys and tokens are left out (server
  addresses are not, so look it over before sharing).
- **Storage:** pools with layout, scrub start, pause and stop; datasets and
  zvols (create, delete); snapshots (browse, search, create, roll back, clone, delete); disks with
  temperatures, their S.M.A.R.T. self-test log and a button to run a short,
  long, conveyance or offline test.
- **Data protection:** periodic snapshot, replication, cloud sync, TrueCloud
  backup and rsync tasks with their last result. Run, stop, enable or
  disable any of them, and add, edit or delete every kind.
- **Shares:** SMB and NFS shares (create, edit, delete), services (start,
  stop, start on boot), NVMe-oF targets on 25.10 and newer (subsystems, zvols
  and files, ports, allowed hosts), S3 object storage (buckets and access keys)
  and WebShare shares on 27, and a read-only view of iSCSI.
- **Apps and VMs:** Docker apps (install from the catalog or a Docker Compose
  file, edit their configuration, start, stop, redeploy, upgrade, delete, or
  update all that have a newer version, after listing them), virtual machines
  (create, edit their processor, memory and boot settings, add, change and
  remove disks, network adapters and other devices, delete) and containers
  (start, stop, restart, and on 27 create, edit, delete and manage devices),
  each with a shell.
- **System:** users and groups (add, edit, lock, delete, one-time passwords),
  API keys, network and certificates (read-only), updates (with the update
  profile on 25.10 and newer) and boot environments, reboot and shut down.
- **Shell:** a terminal on the server, with Esc, Tab, Ctrl+C and arrow keys.
- **API explorer:** every method the server exposes, with its documentation
  and a generated form to call it, so anything without its own screen is
  still reachable.
- **Tablets:** a navigation rail and a two-column dashboard on wide screens.
- **App updates:** looks for a newer release on GitHub when the app opens
  (switch it off in Settings), shows the release notes, and lets you skip a
  version. On Android it downloads the APK and opens the installer; on iOS it
  opens the release page. The Google Play version has no update check or
  installer (Play updates it); it keeps the release notes.
- **Settings:** theme, haptics, shell font size and keys, trusted
  certificates, and a link to the app's language page.
- **Languages:** English and Hungarian. The language is chosen in the phone's
  own settings for the app (iOS Settings, and Android 13 or newer); Android 12
  and older pick it inside the app.

## Supported TrueNAS versions

| TrueNAS | API | Status |
|---|---|---|
| 25.04 (Fangtooth) | `v25.04.x` | Supported |
| 25.10 (Goldeye) | `v25.10.x` | Supported |
| 26.0 and later | `v26.0.0`, `v27.0.0`, ... | Supported |

The app reads `GET /api/versions` and connects to the newest API version it
understands, then discovers the available methods with `core.get_methods`, so
features appear or hide based on what your server offers. The legacy REST API
(removed in TrueNAS 26) is never used.

## Supported phones

| | Minimum | Recommended |
|---|---|---|
| iOS | 15.0 | 16.2 or newer, 26 for the design the app is drawn after |
| Android | 7.0 (API 24) | 13 or newer, 16 for live updates |

- **iOS 16.2** is needed for the Live Activity that shows job progress on the
  lock screen.
- **iOS 17** is needed for the home screen widgets, which let you choose the
  server when you add one.
- **iOS 26** is the look the interface follows (liquid glass tab bar, alerts and
  menus). The app draws that glass itself, so older versions get the same
  layout.
- **Android 13** adds the per-app language page and the notification
  permission prompt. On Android 12 and older the language is picked inside the
  app.
- **Android 16** adds live updates, so job progress can show in the status bar
  and on the lock screen. Older versions show a normal progress notification.

## Install

Download the latest APK or IPA from the
[Releases](https://github.com/ADRIAN3003/truenas-mobile/releases) page.

- **Android:** install the APK for your CPU, which is `arm64-v8a` on nearly
  every phone made in the last decade (for example
  `truenas-mobile-v0.1.3-arm64-v8a-release.apk`). You may need to allow
  installs from unknown sources. After that the app can update itself: it
  downloads the new APK from the Releases page and opens the installer.
- **iOS:** the IPA is unsigned. Sideload it with a tool such as
  [AltStore](https://altstore.io/) or [Sideloadly](https://sideloadly.io/),
  which sign it with your Apple ID. The IPA holds a second bundle, the
  `JobActivityWidget` extension, for the lock screen progress; the signing tool
  must sign it too: keep app extensions in the sideloading tool's options
  (Sideloadly: leave "Remove app extensions" off; with a free Apple ID the
  extension needs one of your three app slots). When the extension is missing
  the Dynamic Island stays empty, and Settings > Notifications says so. It is
  also empty when the tool signs the extension badly: iOS then kills it as it
  starts ("CODESIGNING: Invalid Page" in its crash log). That happened with
  Sideloadly on iOS 27; the same build installed with `flutter install
  --release` (Xcode signing) works. The activity only moves while the app
  runs; there is no push server, so it goes stale some time after the app is
  left. The widgets live in the same extension and share their data with the
  app through the App Group `group.hu.adrian.truenasmobile`: Xcode registers
  the group for your team the first time you build with automatic signing, and
  a sideloading tool has to keep the group when it re-signs, or the widgets
  stay empty and say so (the app itself works either way). Sideloadly drops
  the group; installing with `flutter install --release` keeps it. For the
  widgets to fetch their own data the app also puts the saved servers' sign-in
  details in a Keychain group shared with the extension
  (`<team>.hu.adrian.truenasmobile.shared`, readable after the first unlock,
  this phone only); without that group they only show what the app saved.
  Accounts that need a 2FA code cannot sign in from a widget. The Siri and
  Shortcuts actions read the same details (the app's own `ShortcutIntents.swift`
  and the extension share `Shared/ServerLink.swift`), so they also need that
  group.

## Build from source

Requirements: [Flutter](https://docs.flutter.dev/get-started/install) (stable
channel), Android SDK for Android, Xcode on macOS for iOS.

```sh
git clone https://github.com/ADRIAN3003/truenas-mobile.git
cd truenas-mobile
flutter pub get
flutter run --flavor github      # Android device or emulator (iOS: flutter run)
flutter test                     # unit and widget tests
flutter build apk --release --flavor github   # Android, as on GitHub Releases
flutter build appbundle --release --flavor play  # Android, for Google Play
flutter build ipa --no-codesign  # iOS (macOS only)
```

Android has two flavors: `github` (updates itself from GitHub Releases) and
`play` (no updater and no install permission, as Google Play requires). See
[docs/GOOGLE_PLAY.md](docs/GOOGLE_PLAY.md).

## Releases

Pushing a tag like `v0.1.0` runs the release workflow, which builds the APKs,
an AAB for Google Play and an IPA and attaches them to a GitHub Release. How to
upload the AAB to Play Console: [docs/GOOGLE_PLAY.md](docs/GOOGLE_PLAY.md).

To sign Android releases, add these repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 < upload-keystore.jks \| tr -d '\n'` (works on macOS and Linux) |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password |
| `ANDROID_STORE_PASSWORD` | keystore password |

Without them, every release APK is signed with a new throw-away debug key, and
Android refuses to install one release over another ("app not installed" or
"unable to update"). [`tools/make-android-keystore.sh`](tools/make-android-keystore.sh)
makes the key and prints the four values. Keep the key file: with a lost key,
everyone has to uninstall the app before updating. Moving from debug-signed
builds to a signed one also needs one uninstall, which removes the saved
servers from the phone.

## Translations

The app ships in English and Hungarian, with English as the base. All UI
text lives in ARB files under [`lib/l10n/`](lib/l10n/), and `app_en.arb` is
the template. To add a language:

1. Copy `lib/l10n/app_en.arb` to `app_<locale>.arb` (for example
   `app_de.arb`), set `"@@locale"` and translate the values.
2. Add the locale to `CFBundleLocalizations` in `ios/Runner/Info.plist` and
   to `android/app/src/main/res/xml/locales_config.xml`, which is how the
   phone's per-app language page learns about it.
3. Run `flutter gen-l10n` (it also runs automatically on build).

## Screenshots

The screenshots in [`docs/screenshots/`](docs/screenshots/) are rendered from
the test suite's fake server. To regenerate them:

```sh
SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

The same run also lays them out in `overview.png`, the single image at the
top of this README, so it scales to the screen on phones.

### Google Play graphics

The store listing images are in [`docs/play-store/`](docs/play-store/): the
phone screenshots (1080 x 1920, Android look) come from the same test run,

```sh
SCREENSHOTS=1 flutter test test/screenshots --update-goldens --plain-name 'play store'
python3 tools/make-play-graphics.py --icon path/to/app-icon-1024.png
```

and the script makes the 512 x 512 icon and the 1024 x 500 feature graphic.

## AI usage

Most of this app's code, tests and documentation were written by an AI
assistant, [Claude](https://claude.ai) (Claude Code, through Claude
Projects), working under the direction of the maintainer. The maintainer
chose what to build, reviewed the changes, and tests each release on real
devices against a real TrueNAS server. Automated checks (formatting,
analysis and tests) run on every pull request.

AI-written code can still contain mistakes. Please
[open an issue](../../issues) if you find one, and see the disclaimer below
before pointing the app at a server that holds data you care about.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
for setup, the checks to run before opening a PR, and the project conventions.

## Privacy

The app has no analytics, tracking or backend of its own: it talks to your
TrueNAS server and, in the builds from GitHub, for update checks, GitHub. See the
[privacy policy](PRIVACY.md) for what is stored on the phone and what is sent
where. It is also linked from Settings > About in the app.

## License

[MIT](LICENSE)

## Disclaimer

This is an independent, community project. It is not affiliated with or
endorsed by iXsystems, Inc. TrueNAS is a registered trademark of iXsystems, Inc.
