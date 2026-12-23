import 'package:flutter/services.dart' show appFlavor;

/// The Android flavor of the Google Play bundle (`--flavor play`). The APKs on
/// GitHub Releases are `github`; iOS and tests have no flavor.
const playFlavor = 'play';

/// True in the build made for the Apple App Store
/// (`flutter build ipa --dart-define=APP_STORE=true`). The App Store does not
/// allow an app to offer another way of installing or updating itself, so
/// this build is updated by the App Store only, like the `play` flavor.
const appStoreBuild = bool.fromEnvironment('APP_STORE');

/// Whether this build may look for, download and install a newer version of
/// itself from GitHub Releases.
///
/// Google Play and the App Store do not allow an app to update itself any
/// other way than through the store, so the `play` flavor and the App Store
/// build have no updater at all: no
/// REQUEST_INSTALL_PACKAGES permission and no installer code on the native
/// side (`android/app/src/play`), and here the update rows in Settings and the
/// start-up check are left out. The release notes stay: they only read GitHub
/// when the user opens them.
bool get selfUpdateAllowed => appFlavor != playFlavor && !appStoreBuild;

/// Whether this build came from an app store (Google Play or the Apple App
/// Store), so there is a store listing the user can rate it on.
bool get installedFromStore => appFlavor == playFlavor || appStoreBuild;
