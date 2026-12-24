# Publishing on the Apple App Store

How to get the iOS app from this repository onto the App Store, what was
checked against the App Store Review Guidelines, and the text to paste into
App Store Connect. Nothing here needs a server of ours: the app only talks to
the TrueNAS the user points it at.

## What the App Store build is

Same code and bundle id (`hu.adrian.truenasmobile`, the widget extension is
`hu.adrian.truenasmobile.JobActivityWidget`), built with one extra flag:

```sh
flutter build ipa --release --dart-define=APP_STORE=true \
  --build-name=0.3.0 --build-number=<higher than any build uploaded before>
```

`APP_STORE=true` (`lib/core/distribution.dart`, `appStoreBuild`) switches off
the GitHub update check, "Check for updates" and the update switch in
Settings, exactly like the Google Play flavor. The App Store does not allow an
app to offer another way of installing or updating itself, and the unsigned
IPA on GitHub Releases keeps its updater. Release notes stay (read from GitHub
only when the user opens them).

## Review against the guidelines

| Area | Status |
|---|---|
| 2.1 App completeness / demo access | Needs the reviewer to reach a NAS: use the demo TrueNAS VM and put its address and login in the review notes (below). The app has no demo mode. |
| 2.4.5 self-updating, other install routes | Fixed: `APP_STORE=true` removes the GitHub updater. |
| 2.5.2 downloading code | OK. The web shell runs commands on the user's server, nothing runs on the phone. |
| 3.1 payments | OK. Free, no in-app purchases, no ads. |
| 4.1 / 5.2 copycats, trademarks | Done. "TrueNAS" is iXsystems' trademark and the home screen name today is "TrueNAS Mobile", which can read as the official app. The store name is "NAS Companion for TrueNAS" (as on Play) and the home screen name (`CFBundleDisplayName`, both Info.plist files) is now "NAS Companion"; the description says the app is independent. The icon has no TrueNAS logo. |
| 4.2 minimum functionality | OK, a full admin tool. |
| 4.8 login services | OK. No third-party sign-in. |
| 5.1.1 privacy policy, data collection | OK. Policy at `PRIVACY.md` and in Settings > About. Nothing is collected by the developer. |
| 5.1.1(v) account deletion | N/A, no accounts. |
| Privacy manifests (ITMS-91053) | Fixed: `PrivacyInfo.xcprivacy` in Runner and in the widget extension (required-reason APIs: file timestamp, user defaults, boot time). Flutter and the plugins ship their own. If App Store Connect emails an "ITMS-91053" warning anyway, add the category it names to `ios/Runner/PrivacyInfo.xcprivacy`. |
| Export compliance | Fixed: `ITSAppUsesNonExemptEncryption = false` (only standard TLS and SHA-256 certificate fingerprints). Answer "No" if asked about proprietary encryption. |
| Purpose strings | Present: Face ID, local network. No camera, photos, location, mic or contacts used. |
| App Transport Security | `NSAllowsArbitraryLoads` is on, because users connect to a NAS by IP address or name over plain `http` or with a self-signed certificate. App Review asks for a reason: use the text below. |
| Background modes | Only `fetch` (the 15-minute alert check). No location, audio or VoIP. |
| Live Activities, widgets, Siri | OK, optional features, no push server. |
| Screenshots | Made: `docs/app-store/iphone-6.3` (1206x2622, what the "medium display" slot takes), `docs/app-store/iphone` (1320x2868, 6.9" slot, 7 images each) and `docs/app-store/ipad` (2752x2064 landscape, 7 images), regenerated with `SCREENSHOTS=1 flutter test test/screenshots --update-goldens --plain-name "app store"`. They show the made-up demo server, not real data. The test renderer cannot draw the iOS glass, so the tab bar is a frosted look-alike; swap in Simulator shots if you want the real glass. Captioned versions of all three sets (brand-blue background and a short headline, the first three are what App Store search results show) are in `docs/app-store/marketing/`, made by `python3 tools/make-store-screenshots.py`. The App Store has no header banner like Google Play's feature graphic. |
| Age rating | 4+ (no objectionable content). |

## One-time Apple setup

1. developer.apple.com > Identifiers: Xcode's automatic signing creates these
   when you pick team `2K94V5JCPQ`, otherwise add them yourself:
   - `hu.adrian.truenasmobile` with App Groups and Keychain sharing
   - `hu.adrian.truenasmobile.JobActivityWidget` with App Groups
   - App Group `group.hu.adrian.truenasmobile`
2. App Store Connect > Apps > New app: iOS, name **NAS Companion for
   TrueNAS**, primary language English (add Hungarian), bundle id
   `hu.adrian.truenasmobile`, SKU e.g. `truenas-mobile`.

## Build and upload (on the Mac)

```sh
cd ~/Documents/development/truenas-mobile
git pull
flutter build ipa --release --dart-define=APP_STORE=true --build-number=<N>
open build/ios/archive/Runner.xcarchive    # Xcode Organizer > Distribute App > App Store Connect > Upload
```

(or `xcrun altool` / the Transporter app with `build/ios/ipa/*.ipa`). Both
targets must be signed with team `2K94V5JCPQ` (Xcode > Runner > Signing &
Capabilities, "Automatically manage signing"). After processing, the build shows
up in TestFlight: install it once from there and check widgets, Live Activity
and the app lock before submitting.

## Listing text (English)

- **Name** (30): NAS Companion for TrueNAS
- **Subtitle** (30): Monitor and manage your NAS
- **Category**: Utilities (secondary: Productivity)
- **Keywords** (100): `truenas,nas,zfs,storage,pool,snapshot,smb,nfs,server,monitor,admin,docker,vm,shell,scrub`
- **Support URL**: https://github.com/ADRIAN3003/truenas-mobile/issues
- **Marketing URL**: https://github.com/ADRIAN3003/truenas-mobile
- **Privacy policy URL**: https://github.com/ADRIAN3003/truenas-mobile/blob/main/PRIVACY.md
- **Copyright**: 2026 Adrián (your full name)

**Promotional text** (170):
Check your pools, alerts and jobs, start and stop apps, and open a shell on
your TrueNAS from your phone. Free and open source.

**Description**:

NAS Companion is a free, open source app for looking after your own TrueNAS
server from your phone. It is an independent project and is not affiliated
with or endorsed by iXsystems, Inc. TrueNAS is a trademark of iXsystems, Inc.

Connect to TrueNAS 25.04 or newer (direct, behind a reverse proxy, or over
VPN/Tailscale) and:

- See pool health, CPU, memory, network and disk history at a glance
- Read alerts and get a notification when something needs attention or a scrub,
  replication or cloud sync finishes
- Follow running jobs live, also in the Dynamic Island and on the Lock Screen
- Browse datasets, snapshots and disks, and run SMART tests
- Manage SMB, NFS and iSCSI shares and system services
- Install, update, start, stop and read the logs of apps; create and edit
  virtual machines
- Manage users and groups, snapshot, replication, cloud sync and rsync tasks
- Open a web shell, or call any API method from the built-in explorer
- Lock the app with Face ID, add Home Screen widgets, use Siri and Shortcuts
- Wake a sleeping server with Wake-on-LAN
- Manage several servers; English and Hungarian

Your passwords stay on your phone (Keychain) and go only to your server. There
is no account, no analytics and no ads.

Notifications are checked by the phone itself about every 15 minutes, so
timing is up to iOS.

**What's new (first version)**: First release on the App Store.

## App Privacy answers

- Data collection: **Data Not Collected** (everything stays on the phone or
  goes to the user's own server; the developer receives nothing).
- Tracking: **No**.

## Notes for App Review

Paste into App Information > Review Notes, and fill in the demo details:

> NAS Companion is a client for TrueNAS storage servers (the user's own
> server). It needs a server to show anything, so we provide a demo TrueNAS:
> Address: `<host or IP>` Port: `<port>`
> User: `playreview` Password: `<password>`
> (The server uses a self-signed certificate: the app shows its fingerprint,
> tap Trust.)
>
> Why App Transport Security is relaxed (`NSAllowsArbitraryLoads`): users
> connect to their own NAS by IP address or local name, often over plain HTTP
> or with a self-signed certificate, so no fixed list of domains exists. The
> app pins the certificate fingerprint when the user trusts one.
>
> Optional features: Face ID app lock, local notifications (a background fetch
> asks the user's own server for alerts, no push service), Home Screen widgets
> and a Live Activity for running jobs, Siri/Shortcuts actions, Wake-on-LAN
> (local network permission). The app has no accounts, in-app purchases or
> ads, and sends nothing to the developer.
> TrueNAS is a trademark of iXsystems, Inc.; this app is independent and says so
> in its description.

Keep the demo VM running for the whole review (usually 1 to 3 days) and check
the login from outside your own network first.

## After approval

Release manually or automatically as you prefer. Later versions: bump
`version:` in `pubspec.yaml`, build with a higher `--build-number`, upload,
add "what's new", submit.
