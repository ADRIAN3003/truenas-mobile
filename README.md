<p align="center">
  <img src="docs/icon/icon-1024.png" width="96" alt="TrueNAS Mobile app icon">
</p>

<h1 align="center">TrueNAS Mobile</h1>

Manage your TrueNAS servers from your phone. TrueNAS Mobile is an app for
Android and iOS that works with TrueNAS **25.04 and newer**.

![Server list, dashboard on Android and iOS, storage, apps, and the More and data protection screens in the dark theme](docs/screenshots/overview.png)

## Features

- **Servers:** save as many as you like and see them all on one screen. Sign in
  with an API key (recommended) or a password with 2FA. Self-signed
  certificates work, and Wake-on-LAN can start a sleeping NAS.
- **Dashboard:** pool health, alerts, live CPU, memory and network, and history
  charts.
- **Storage:** pools and scrubs, datasets, zvols, snapshots, and disks with
  temperatures and S.M.A.R.T. tests (where your TrueNAS version has them).
- **Data protection:** snapshot, replication, cloud sync, TrueCloud backup and
  rsync tasks, with custom schedules.
- **Shares and services:** SMB, NFS and services. NVMe-oF targets on 25.10 and
  newer, S3 and WebShare on 27, and a read-only view of iSCSI.
- **Apps and VMs:** install, configure and update apps and read their logs,
  create and edit virtual machines, and manage containers.
- **System:** users and groups, updates, boot environments, reboot and shut
  down. API keys, network and certificates are read-only.
- **Shell and API explorer:** a terminal on the server, and a way to call any
  API method that has no screen of its own.

On the phone:

- Notifications for new alerts and finished tasks.
- Job progress in the app, on the lock screen and in the Dynamic Island (iOS),
  or as a notification (Android).
- Home screen widgets for pools, CPU and memory, alerts and activity.
- Siri and Shortcuts on iOS, home screen shortcuts on Android.
- App lock, light and dark themes, tablet layout.
- English and Hungarian.

There is no push server: how often notifications, widgets and progress update
is up to your phone. Accounts that need a 2FA code cannot be used by
background notifications, widgets or Siri on their own.

## Requirements

- **TrueNAS 25.04 or newer** (25.04, 25.10, 26 and 27). What you see depends on
  what your server offers. The app is tested on a real 25.04 server; newer
  releases are so far only checked against the TrueNAS source code.
- **iOS 15 or newer.** Siri needs iOS 16, lock screen progress 16.2, widgets
  17.
- **Android 7 or newer.**

## Install

Download the app from the
[Releases](https://github.com/ADRIAN3003/truenas-mobile/releases) page.

**Android:** install the `arm64-v8a` APK, which fits nearly every phone. You may
need to allow installs from unknown sources. Later updates can be installed from
inside the app.

**iOS:** the IPA is unsigned, so sideload it with
[AltStore](https://altstore.io/) or [Sideloadly](https://sideloadly.io/).

- Keep app extensions when signing: lock screen progress and widgets need them.
- With Sideloadly, widgets stay empty, Siri and Shortcuts do not work, and the
  Dynamic Island may stay blank. Installing your own build with Xcode signing
  (`flutter install --release`) avoids this.

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install), plus the
Android SDK or Xcode.

```sh
git clone https://github.com/ADRIAN3003/truenas-mobile.git
cd truenas-mobile
flutter pub get
flutter run                  # on Android: flutter run --flavor github
```

## Contributing

Issues and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) covers
setup, tests, translations, screenshots and releases.

## AI usage

Most of this app was written by [Claude](https://claude.ai), an AI assistant,
under the maintainer's direction. AI-written code can contain mistakes, so
please [open an issue](../../issues) if you find one, and take care with a
server that holds data you care about.

## Privacy

No analytics, no tracking and no server of its own. The
[privacy policy](PRIVACY.md) says what is stored on the phone and what is sent
where.

## License

[MIT](LICENSE)

## Disclaimer

This is an independent, community project. It is not affiliated with or
endorsed by iXsystems, Inc. TrueNAS is a registered trademark of iXsystems, Inc.
