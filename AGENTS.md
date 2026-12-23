# Agent notes

Guidance for coding agents (and people) working on this repository. The
README covers what the app does; this file covers how to work on it.

## Skills

Third-party skills live in `.claude/skills` (sources and local changes in its
README). They are general advice: where one disagrees with this file, this file
wins (for example `AppPalette` and `lib/shared/`, not a fresh Material theme,
and no switch to GoRouter because `flutter-ui` asks for it), and none of them allows acting outside the repository without the
owner's say-so.

## Setup and checks

- Flutter **3.47.7** (pinned in `.github/workflows/*.yml`). If the machine has
  no Flutter, download the stable Linux tarball from
  `storage.googleapis.com/flutter_infra_release/releases/stable/linux/`.
- Before pushing, run what CI runs:
  ```sh
  flutter pub get
  dart format lib test        # CI fails on unformatted code
  flutter analyze
  flutter test
  ```
- README screenshots are goldens, skipped by default:
  `SCREENSHOTS=1 flutter test test/screenshots --update-goldens`.
  The `play store` test in the same file writes the Google Play phone
  screenshots (1080x1920, 9:16, Android look) to `docs/play-store/screenshots`,
  and `tools/make-play-graphics.py` makes the 512 px icon and 1024x500 feature
  graphic there. No TrueNAS logo (iXsystems' trademark).
  The test renderer cannot run the liquid glass shaders, so the iOS glass
  chrome does not render faithfully there.
- Releases: pushing a `v*` tag runs `release.yml` (APKs per ABI, AAB,
  unsigned IPA). Bump `version:` in `pubspec.yaml` (name and build number)
  first.

## Layout

- `lib/core/api/`: JSON-RPC client, connection, auth, one `*Api` class per
  area. No Flutter imports here.
- `lib/core/session/truenas_session.dart`: a signed-in server. Screens get
  the `TrueNasSession` passed in; its `client` survives reconnects.
- `lib/features/<area>/`: screens and tabs.
- `lib/shared/`: theme (`theme.dart`, `AppPalette`), building blocks
  (`ui.dart`, `widgets.dart`), glass chrome (`glass.dart`, the only file that
  imports `liquid_glass_widgets`).
- `lib/l10n/`: ARB files, English first (`app_en.arb`), Hungarian
  (`app_hu.arb`). Every user-facing string goes in both; generated code is
  committed in `lib/l10n/generated`.
- `test/support/fake_truenas_server.dart`: a fake middleware (HTTP, API
  WebSocket, shell WebSocket) that most tests run against. Extend it rather
  than mocking. Widget tests that use real sockets need
  `HttpOverrides.global = null`.

## TrueNAS API facts

- Only the JSON-RPC 2.0 WebSocket at `/api/<version>` is used. REST is gone
  in TrueNAS 26. `GET /api/versions` lists versions; pick the newest the app
  supports. Minimum server: 25.04.
- Gate features on `core.get_methods` (`MethodCatalog`), not on version
  strings. Known splits: `zfs.snapshot` (25.04) vs `pool.snapshot` (25.10+);
  `service.start/stop/restart` (25.04) vs the `service.control` job (25.10+);
  `virt.instance.*` (25.04/25.10) vs `container.*` (26+);
  `update.check_available/update.update` (25.04) vs
  `update.status/update.run` (25.10+); SMB `ro` vs `readonly`.
- 25.04 `group.query` cannot `order_by` name; sort client side.
- 27 (checked against the `TS-27.0.1` middleware source, not on a real NAS):
  `pool.snapshot.query` returns no properties unless `extra.properties` names
  them, and `creation` is in seconds (`{$date}` before). Scheduled scrubs are
  `zpool.scrub.run` jobs, and so is the daily "is one due?" check, which ends
  at once without a progress description (`TrackedJob.isNoop`).
  `pool.scrub.scrub` is deprecated but served. `vm.device.nic_attach_choices`
  groups names under `BRIDGE`/`MACVLAN`. `virt.instance.*`, `smart.test.*`
  and `disk.smart_attributes` are gone. New fields the app shows:
  `action_required` on apps, `video_model` on VMs, `webshare` on users.
- To check a new release, compare the models under
  `src/middlewared/middlewared/api/<version>` in `truenas/middleware` at its
  tag, then read the plugin behind each method the app calls: the snapshot
  change above does not show in the models.
- Login is tied to the socket. Phones drop sockets in the background, so
  `ReconnectingJsonRpcClient` reconnects and signs in again; event
  subscriptions renew on its `reconnected` stream.
- Shell: `auth.generate_token [300, {}, true, true]`, then the WebSocket at
  **`/websocket/shell/`** (the nginx path; `/_shell` is internal to the NAS
  and fails from outside, e.g. behind a reverse proxy). Send
  `{token, options}`, wait for `{msg: connected, id}`, then binary frames
  both ways; resize with `core.resize_shell(id, cols, rows)`.
- Users often run the NAS behind a reverse proxy (e.g. Nginx Proxy Manager)
  on 443, so never assume the NAS's own port or paths beyond what its nginx
  serves.

## Conventions

- Screens must hold at large text (1.6x), in Hungarian, on a tablet and on a
  phone on its side: no fixed `trailing` text that can eat a `ListTile`, and
  no label that can only overflow.
- Fields of a dialog form are a `Column(spacing: 12)`; dropdowns take
  `style: textTheme.bodyLarge` (their default is heavier than a text field's
  value). A screen that failed to load shows `LoadErrorView` (with Try again),
  and `AsyncBody` does that itself. Secondary (tonal, segment, chip) selection
  is the accent's soft tint, not the teal `secondary`.
- A list row with controls beside its title and more than a line of detail
  is a `DetailRow` (`ui.dart`), so the detail gets the full width. Pages cap
  their content with `ReadableWidth` (`AsyncBody` does it). Home shows health
  (alerts, pools) before live numbers; rarely needed facts go in its System
  card. App and VM actions use `ActionGrid`.
- A tab's list gets `ChromeInsets.pad`: the server screen adds the floating job
  card's height to the bottom inset, and each tab has its own
  `PrimaryScrollController` (tapping the open tab again scrolls to the top).
- One branded design with platform-adaptive controls (`isCupertino`), not
  separate Material and Cupertino UIs. iOS gets liquid glass chrome.
- On iOS the chrome is `liquid_glass_widgets`, used through its own widgets
  rather than our look-alikes. Read `.claude/skills/liquid-glass-widgets/SKILL.md`
  (the package's own guide, copied from its repo) before touching glass; its
  rules apply (public import only, no glass inside glass, `GlassTabBar.bottom`,
  `GlassDialog`, `GlassSwitch`, ...). `glass.dart` is still the only file that
  imports the package, and the adaptive wrappers below pick the glass widget on
  iOS and the Material one elsewhere.
- Dialogs, choices and "more" menus go through `lib/shared/dialogs.dart`
  (`AppDialog` with `showAppDialog`, `showAppChoice`, `AppPopupMenu`), never
  `AlertDialog`, `showDialog`, `showModalBottomSheet` or `PopupMenuButton`
  directly. `dialogAction` (same file) makes the buttons, never a bare
  `TextButton`/`FilledButton`. On iOS an `AppDialog` is a `GlassAlert` and a
  choice a glass sheet (both in `glass.dart`), a menu the package's
  `GlassMenu`. The alert and the sheet are built on the package's `GlassCard`
  rather than its `GlassDialog` and `showGlassActionSheet`, because those
  cannot be restyled and looked wrong on a phone: the alert's buttons are
  see-through with a coloured glow and a small fixed radius, the sheet is 65%
  see-through and its text has no `Material` to sit on (yellow underlines). So
  ours have a mostly opaque fill over the glass (`_GlassPanel`), a 34 radius,
  and solid capsule buttons (the main one in the accent colour, the rest
  grey, a destructive label red), 1 to 3 per alert. A route has no `Material`,
  so anything that draws text on its own (a sheet) wraps itself in one.
  Keep the glass itself plain (no tint or rim of our own). The two places
  that do set glass colour on purpose: the panel's fill, and the tab bar,
  which is tinted with the page colour because the package's own 24% white
  wash made it a light slab on a dark theme. The one other colour on the tab
  bar is the selected tab's icon and label in the accent colour; the package
  draws a selected tab a second time, 15% larger and heavier, which clipped
  the "D" of Dashboard, so `glass.dart` sets `magnification: 1` and equal
  label weights, and the tab labels stay short ("Home").
- Switches, sliders and segmented controls are `AppSwitch`/`AppSwitchTile`,
  `AppSlider` and `AppSegments` (in `ui.dart`): `GlassSwitch`, `GlassSlider`
  and `GlassSegmentedControl` on iOS (the segments are 58 high so an icon and
  its label fit). Pass `inGlass: true` to `AppSegments` in a dialog (glass
  inside glass distorts). Not ported yet: the scaffolds and app bars (still
  `Scaffold`/`AppBar` with our own `GlassTopEdge` and `ChromeInsets`, instead
  of `GlassScaffold`/`GlassAppBar`), buttons, text fields and snackbars (a
  `GlassToast` needs a live context and would sit over the tab bar).
- Native UIKit glass (the `native_liquid_glass` package: `UITabBar`, `UISwitch`,
  `UISlider` and `UISegmentedControl` as platform views, PRs #73 to #75) was
  tried and dropped. A native view sits above Flutter's surface, so it showed
  through the lock cover, did not follow a page being dragged or sliding in,
  and trailed the page while the keyboard moved it; the workarounds (swapping
  in look-alikes, hiding the tab bar) flipped between two looks. Do not bring
  it back without a way around that. The iOS 27 system glass slider cannot be
  read by the shader look-alikes either.
- Haptics go through `lib/shared/haptics.dart` (switched off by
  `Haptics.enabled`, which the settings notifier keeps in step). Use
  `AppRefreshIndicator`, `AppSwitch` and `AppSwitchTile` (in `ui.dart`)
  instead of the bare Material widgets so pull to refresh and switches tick;
  the Material switch makes no haptic of its own, even in its iOS look.
- App settings (theme, language, haptics, leave warnings, shell font and
  keys) live in `lib/core/settings/` and are read with
  `ref.watch(settingsProvider)`; `main.dart` loads them before `runApp`.
  Add a setting to `AppSettings` (with a default, and a `fromJson` that
  tolerates old or damaged data), a row in
  `lib/features/settings/settings_screen.dart` and both ARB files. The shell
  screen reads them, so widget tests that pump it need a `ProviderScope`.
- The app opens a default server by itself at start (`OpenDefaultServer`,
  on only when `main` turns `openDefaultServerProvider` on): the one chosen in
  settings (`defaultServerId`), a single saved server when nothing was chosen,
  none when `''` was. See `defaultServer` in `lib/core/instances/`. Settings
  are also one tap away inside a server (gear in its app bar).
- Language is chosen on the phone's own page for the app where there is one:
  iOS Settings, and "App languages" on Android 13+ (`locales_config.xml`,
  `android:localeConfig`, `Info.plist` `CFBundleLocalizations`). There the
  settings row only opens that page (`SystemLanguage`,
  `systemLanguagePageProvider`) and the stored `language` is ignored. Android
  12 and older, and tests, keep the in-app picker. A new language goes in the
  ARB files, `locales_config.xml` and `Info.plist`.
- Live job progress (`lib/core/jobs/`, `lib/features/jobs/`): `JobTracker`
  follows scrubs, replications, app/system updates and cloud/rsync tasks
  (`JobKind.ofMethod`; `core.bulk` counts as the method it runs, which is how
  "update all apps" looks) from the `core.get_jobs` events plus a 15 s
  `core.get_jobs` poll while one runs (the poll also reconnects a dropped
  socket and tells stale from live). `JobActivitySync` mirrors them onto
  `LiveProgress` (method channel `hu.adrian.truenasmobile/live_progress`):
  ActivityKit on iOS (`ios/Runner/LiveProgressPlugin.swift`, drawn by the
  `JobActivityWidget` extension, whose `JobActivityAttributes.swift` in
  `ios/Shared` is compiled into both targets) and a notification on Android
  (`LiveProgressPlugin.kt`, a promoted ongoing progress notification on
  Android 16). `JobMonitor` ties them to one open server, `ServerScreen` owns
  it. The in-app card (`JobProgressBanner`) shows one job at a time (running
  ones first, a `PageView` with dots; swipe for the next, and the job you look at
  stays in view when the list changes) and has a close button (hides the jobs
  it showed, not later ones); `JobGaugeButton` is the animated ring in the
  app bar actions. `LiveProgress.support()` (`LiveSupport`) tells a missing
  `JobActivityWidget.appex` (sideloader stripped it: the Dynamic Island is
  empty) from Live Activities switched off; no activity starts without the
  extension, Settings explains, and `ci.yml` checks the unsigned IPA embeds it. There is no push server: the activity is refreshed every 30 s while the
  app runs and goes stale (iOS `staleDate`) or says "not updating" when it
  stops. The widget extension is in `Runner.xcodeproj` by hand (no Xcode here):
  keep "Embed Foundation Extensions" before "Thin Binary" in the Runner phases,
  or the build has a dependency cycle. Setting `liveJobs`.
- App lock (`lib/core/security/biometric_auth.dart`, `lib/features/lock/`):
  setting `appLock`, off by default, offered in Settings > Security only when
  `BiometricAuth.isAvailable` (a biometric or a passcode is set). `AppLockGate`
  sits in `MaterialApp.builder`, above the navigator, and locks at start and on
  `hidden`/`paused`; `inactive` only shows the cover so the app switcher
  snapshot is blank. Changing the setting asks the phone first. `local_auth`
  needs `FlutterFragmentActivity`, an AppCompat launch theme and `USE_BIOMETRIC`
  on Android and `NSFaceIDUsageDescription` on iOS (all set). Tests use
  `FakeBiometricAuth`; the default provider is `NoBiometricAuth`, `main`
  overrides it. The lock screen is the app icon (`assets/app_icon.png`) on the
  page colour, in the same spot as the launch screens (iOS `LaunchScreen`
  with the `LaunchBackground` colour set, Android `launch_background` with
  `colors.xml`, both light and dark), and a cold start waits
  `lockPromptDelayProvider` before the phone's prompt so the launch screen
  (white before) is never what sits behind Face ID. If the page colours in
  `AppPalette` change, change those too.
- Alert notifications (`lib/core/notifications/`): setting `alertNotifications`
  (off by default) and `alertLevel` (critical or warning and up), under
  Settings > Notifications. There is no push server, so the phone's own
  scheduler (Android WorkManager, iOS BGAppRefreshTask, both through
  `workmanager`) runs `alertCallbackDispatcher` about every 15 minutes in a
  headless isolate, which reads the settings and servers from secure storage
  and runs `AlertWatcher`: sign in quietly (a server that needs a certificate
  prompt or a 2FA code is skipped), `alert.list`, notify once per new active
  alert at or above the level through `flutter_local_notifications`. Seen ids
  are kept per server in `alertwatch.v1`; a server seen for the first time, and
  the moment the setting is turned on, only record (old alerts are not news).
  iOS decides when it really runs (and not after the app is swiped away), so
  never promise timing. `SecureKeyValueStore` uses Keychain `first_unlock` so
  the check can read the servers while the phone is locked. Native bits: iOS
  `UIBackgroundModes` fetch, `BGTaskSchedulerPermittedIdentifiers`, and
  `AppDelegate` (`setPluginRegistrantCallback`, `registerLaunchHandlers`, needed
  with the scene lifecycle, and `registerPeriodicTask(withIdentifier:)` for the
  alert task: iOS only takes a BGTask handler registered before launch ends, a
  later `BGTaskScheduler.register` (what Dart's `registerPeriodicTask` does the
  first time) raises an exception that kills the app, so the id in `AppDelegate`,
  `Info.plist` and `_taskName` must match); `turnOn` never throws, it returns
  an `AlertTurnOn`; a tap on a notification opens that server's alerts: the
  payload is the server id, `main` initialises the plugin at start
  (`LocalAlertNotifier.listenForTaps`: taps while running, and the launch
  notification) and hands it to `pendingAlertServerProvider`, which
  `OpenAlertFromNotification` (inside `OpenDefaultServer`, which steps aside
  for it) turns into `ServerScreen(openAlertsOnStart: true)`; Android `POST_NOTIFICATIONS`, core library
  desugaring, and the `ic_stat_alert` icon kept by `res/raw/keep.xml`. Tests
  fake the phone with `FakeAlertNotifier`/`FakeBackgroundScheduler`
  (`test/support/alert_fakes.dart`) and the service provider is off unless
  `main` overrides it.
- Finished-job notifications (`lib/core/notifications/job_watch.dart`, setting
  `jobNotifications`, on by default, shown under Settings > Notifications once
  alert notifications are on): the same background check also tells when a
  scrub, replication, cloud sync, cloud backup or rsync task ended (done or
  failed; aborted ones and anything that ended over 24 h ago are skipped).
  `watchJobs` keeps `jobwatch.v1` per server: the highest job id seen and the
  watched jobs that were still running. Next time it asks `core.get_jobs` for
  ids above that (jobs that started and ended in between) and for the
  remembered ones by id. Job ids start again from 1 when the NAS
  restarts: nothing above the old highest id and a newest job below it means
  that, and then every listed job is new. A first look, and the moment the feature is turned
  on, only record. With the setting off it still records, so switching it on
  does not replay old jobs. A job that ended while the app was open is
  reported too if the check runs later (the app does not mark it as seen).
  Own channel (`finished_jobs`); the payload is `job:<server id>`
  (`jobPayloadPrefix`), so a tap opens the server, not its alerts. A failure
  here never holds up the alerts of the same visit. Fake server:
  `FakeTrueNasServer.jobs`, `FakeAlertNotifier.shownJobs`.
- Alert types can be muted (`mutedAlertKinds`, the alert's `klass`, global not
  per server). `AlertWatcher` still records muted alerts as seen, so
  unmuting never replays old ones. The list for Settings > Notifications >
  Alert types is `AlertKindCatalog` (`alertkinds.v1`), filled by each check
  from `alert.list_categories` (titles and categories, optional on a server)
  and from the alerts seen; muting also works from the menu on an alert in the
  Alerts tab. The live job progress switch (`liveJobs`) sits in the same
  Notifications section.
- Hidden job types (`hiddenJobMethods`, global, in `AppSettings`): the menu on
  a job in the Jobs list (`lib/features/server/jobs_tab.dart`) hides every job
  with that `method` (e.g. `cronjob.run`); a row at the bottom opens
  `HiddenJobsScreen` to show them again. `TrueNasSession.jobs(excludeMethods:)`
  sends a `['method','nin',[...]]` filter so the 50 rows are not eaten by hidden
  ones (unconfirmed on a real NAS; the events are filtered client side too).
  Only the history list is affected: `JobTracker`, notifications and widgets
  still see these jobs.
- App install and configuration (`lib/features/workloads/app_catalog_screen.dart`,
  `app_install_screen.dart`, `app_edit_screen.dart`, `app_form.dart`,
  `app_config_state.dart`; `lib/core/models/app_catalog.dart`, `app_values.dart`;
  `WorkloadsApi.catalogApps/catalogDetails/installApp/updateApp/settleJob`). The
  "+" beside "Apps" opens the catalog (`app.available`: `name`, `train`, `title`,
  `categories`, `latest_version`, `installed`, `icon_url`); gated on `app.create`,
  `app.available` and `catalog.get_app_details` (`canInstall`), editing on
  `app.update` and `app.config` (`canEdit`), refresh on `catalog.sync`, and
  `docker.status` (UNCONFIGURED means no pool for apps yet) only explains why
  install is off. The form is drawn from `catalog.get_app_details(name, {train})`:
  `versions[v].schema` has `groups` and `questions` (`variable`, `label`, `group`,
  `schema` with `type`, `default`, `required`, `null`, `enum`, `min`/`max`,
  `private`, `show_if` over sibling variables, `show_subquestions_if` +
  `subquestions` whose values live at the same level as the parent, `attrs` for a
  dict, `items` for a list). `AppValues` builds defaults, hides settings by
  `show_if`, prunes what does not apply before sending (as the web UI does), and
  validates; keys the schema does not know (`ix_volumes`) are kept. Anything the
  form cannot draw falls back to a text field by type, and "Edit as JSON" covers
  the rest (also the only editor for custom apps, whose `app.config` is the
  Compose dict, sent back as `custom_compose_config`). `app.create` takes
  `{app_name, train, catalog_app, version, values}` (custom:
  `{app_name, custom_app: true, custom_compose_config_string}`), `app.update`
  takes `[name, {values}]`; both are jobs. `submitAppJob` waits
  `WorkloadsApi.settleWindow` (10 s; tests shorten it) so a refusal shows on the
  form, then leaves the work to the server (the app shows as deploying in the
  list). The payloads are written from the middleware source and unconfirmed on
  a real NAS: check `app.available` / `catalog.get_app_details` shapes (25.04 may
  nest them differently), `$ref` choices (certificates, interfaces, GPUs) and
  `ix_volume` storage on one. Fake server: `catalog`, `dockerStatus`,
  `catalogApps`, `catalogDetails`, `appConfigs`, `appCreates`, `appUpdates`,
  `appJobState`.
- Virtual machine editor (`lib/features/workloads/vm_screen.dart`,
  `vm_edit_screen.dart`, `vm_device_screen.dart`, `vm_form_fields.dart`;
  `lib/core/models/vm_config.dart`; `WorkloadsApi.vm/vmDevices/vmChoices/createVm/
  updateVm/deleteVm/createVmDevice/updateVmDevice/deleteVmDevice`). A VM row in
  the Apps tab opens `VmScreen` (state, actions, settings, device list); "+" beside
  "Virtual machines" opens `VmEditScreen` (gated on `vm.create`; editing and the
  device list on `vm.update` + `vm.device.query`, delete on `vm.delete`). `VmDraft`
  holds the settings (`vm.query` row in, `toPayload()` out); `vm.update` gets only
  `changesFrom(raw)`, since it merges. A new VM can carry a first disk (new
  zvol: `create_zvol`, `zvol_name` = `pool/name`, `zvol_volsize` in bytes), an
  ISO (`CDROM`) and a NIC in the same `vm.create` call (`devices`), so a refusal
  leaves nothing behind. Devices (`vm.device.*`, `dtype` DISK, RAW, CDROM, NIC,
  DISPLAY, PCI, USB): on 25.04 the kind is `attributes.dtype`, not a field
  beside `attributes` (confirmed on a real NAS), for reads, `vm.device.create`
  and the `devices` of `vm.create` alike; `VmDevice.fromJson` also accepts the
  old top-level one. `vm.device.update` replaces the whole `attributes`, so
  `VmDeviceScreen` starts from the stored set and only overwrites the fields it
  shows; a `dtype` it does not know is edited as JSON. Pickers come from
  `vm.bootloader_options`, `vm.cpu_model_choices`, `vm.device.nic_attach_choices`,
  `vm.device.disk_choices`, `vm.resolution_choices`, `vm.device.bind_choices`,
  `vm.maximum_supported_vcpus` and `vm.random_mac`, each optional (a failed one
  gives an empty list and a text field). Changes to a running VM apply at its next
  start. The payloads are written from the middleware source and unconfirmed on a
  real NAS apart from the device shape above: check the new-zvol path and
  `trusted_platform_module` (only sent when the row has it) on 25.04.
  Fake server: `vmEditor`, `vms`, `vmDevices`. Secure Boot is offered for a
  new UEFI machine only (25.10+ refuses it on `vm.update`), when
  `vm.bootloader_ovmf_choices` has a `secboot` file, which is sent as
  `bootloader_ovmf` because 25.04 keeps plain firmware otherwise. An existing
  machine only shows that it is on. Unconfirmed on a real NAS.
- Container management (26+, `lib/features/workloads/container_screen.dart`,
  `container_edit_screen.dart`, `container_device_screen.dart`,
  `container_image_screen.dart`; `lib/core/models/containers.dart`;
  `lib/core/api/containers_api.dart`). Listing, start, stop and the shell stay
  in `WorkloadsApi`, which also covers Incus on 25.x; on a `container.*` server
  a row also opens `ContainerScreen` and "+" creates one (gated on
  `container.create`, `container.image.query_registry` and
  `container.pool_choices`; edit, delete and devices each on their own
  methods), so 25.x servers see none of it. `container.create` and
  `container.delete` are jobs; `update` and `device.*` are not. Create takes
  `{name, description, autostart, memory, cpuset, time, shutdown_timeout, pool,
  image: {name, version}}` and **no devices**, and the server adds no NIC by
  itself, so the app sends `container.device.create` (`{container, attributes:
  {dtype: NIC, type, nic_attach}}`, null attach = the default bridge) when the
  job ends; if the app is closed during the download the container has no
  network until one is added. `update` gets only what changed and renaming
  needs it stopped. `delete` is `[id, {force, recursive}]` (`force` stops it
  first, `recursive` also destroys snapshots and child datasets).
  `device.update` merges `attributes`; `device.delete` is refused while it
  runs. Device kinds are NIC, FILESYSTEM (`source` under `/mnt`, `target`),
  GPU (`gpu_choices`: PCI address to vendor) and USB (`device` from
  `usb_choices`). Not offered: idmap, capabilities, init command and the
  server-wide `lxc.config` (only its `preferred_pool` is read). Written from
  the `TS-27.0.1` middleware source and unconfirmed on a real NAS: check the
  registry's image names (`distro:release:arch:variant`, other architectures
  than amd64 are hidden), the create job's `result`, the NIC step and the USB
  device names. Fake server: `containerManagement`, `containers`,
  `containerImages`, `holdContainerCreate`, `containerCreateError`,
  `containerHasSnapshots`.
- Apps tab bulk actions hand the work to the server as one `core.bulk` job
  (what the web UI's "Update All" does), so it carries on when the app is
  closed: "Update all", or Select, tick apps, then Update, Start, Stop or
  Restart (`app.upgrade/start/stop/redeploy`, `AppBulkAction`). The tab polls
  the job (`AppBulkRun`, found again on open via
  `WorkloadsApi.activeBulkRun`); its id is `AppBulkRun.jobId`. Gated on
  `core.bulk`. Tests: `FakeTrueNasServer.holdBulk` keeps a job running.
- Home screen widgets (`lib/core/widgets/`, setting `homeWidgets`, on by
  default): pool health, CPU and memory, active alerts, activity (apps with updates, running scrubs and cloud syncs). `serverWidgetData`
  turns pools, alerts and one `reporting.realtime` sample into JSON with the
  text already localized (plurals worked out in Dart, so Swift and Kotlin only
  draw). `HomeWidgetPublisher` merges it into one document (`snapshot.v1`:
  `labels`, `defaultId`, `servers`) through the `home_widget` plugin, which also
  works in the background check's headless engine (the App Group
  `group.hu.adrian.truenasmobile` on iOS, the `HomeWidgetPreferences` file on
  Android); it keeps what it knew of a server it could not reach (marked
  `unreachable`) and drops removed servers. `HomeWidgetListSync` (wraps the first screen in `app.dart`) publishes the saved server list from app start and on every list or setting change, so a widget's server picker is never empty before a server was opened. Two writers of the data: `HomeWidgetSync` in
  `ServerScreen` (on open, every minute, on resume and pause) and the
  background alert check (`AlertWatcher.check(widgets:)`, same visit, same
  session). That check now also runs for widgets: `runBackgroundAlertCheck`
  does something when alert notifications are on or the setting is on and
  `HomeWidgetsBridge.hasWidgets()` (a widget is on a home screen);
  `AlertNotificationService.resume` schedules on the same condition and
  `turnOff(keepForWidgets:)` leaves the schedule alone. iOS: widgets are in the
  `JobActivityWidget` extension (`HomeWidgets.swift`, `HomeWidgetViews.swift`,
  `HomeWidgetData.swift`), `AppIntentConfiguration` with a server picker, so
  iOS 17+ only (`if #available` in the bundle); both targets have an App Group
  entitlement (`Runner.entitlements`, `JobActivityWidget.entitlements`, set in
  the hand-edited `project.pbxproj`). The widget kinds (`TrueNASPools`,
  `TrueNASSystem`, `TrueNASAlerts`, `TrueNASActivity`) must match `_iosKinds` in
  `home_widgets.dart`; the Android providers (`HomeWidgets.kt`,
  `PoolsWidgetProvider` and friends, `WidgetConfigActivity` for the server
  choice) must match `_androidProviders`. Android uses plain `RemoteViews`
  layouts (`res/layout/widget_*.xml`): a progress bar cannot be tinted in a
  RemoteViews below Android 12, so each bar exists once per colour and the
  provider shows one. Widget gallery names are in `res/values*/widget_strings.xml`
  and, on iOS, inline in `HomeWidgets.swift` (the extension has no string
  files). Tests: `FakeHomeWidgets` in `test/support/home_widget_fakes.dart`.
  **iOS widgets fetch their own data** (`WidgetFetch.swift`): the phone rarely
  runs the app's BGAppRefreshTask, and a widget that only shows what the app
  saved went stale, and after one failed background run said "can't reach" for
  good. So each `timeline` call (every 15 min, 5 after a failure; skipped when
  the data is under a minute old, since the three widgets reload together)
  signs in over its own WebSocket (`/api/<lastApiVersion|current>`,
  `auth.login_ex`, `pool.query`, `alert.list`, one `reporting.realtime`
  sample, system trust plus the pinned fingerprint), shapes the result like
  `serverWidgetData` (`WidgetShape`; keep the two in step, and the plural
  templates `poolsAttentionMany` etc. in `homeWidgetLabels`), merges it into
  `snapshot.v1` and keeps the old numbers when the server is down (footer: "Can't
  reach the server · 14:02"). The sign-in details reach the extension through
  `HomeWidgetsBridge.writeCredentials` ->
  `WidgetCredentialsPlugin.swift` -> a Keychain item in the shared group
  `$(AppIdentifierPrefix)hu.adrian.truenasmobile.shared` (`Shared/WidgetKeychain.swift`,
  compiled into both targets; `keychain-access-groups` in both entitlements,
  the app's own group listed FIRST so flutter_secure_storage's default group,
  and with it the saved servers, does not change; `AppIdentifierPrefix` in both
  Info.plists). Never put the secret in the App Group's plain preferences.
  Written on every `publish` (deduplicated), removed when the widgets are
  switched off or the last server is deleted. A 2FA account cannot sign in
  there. Without the Keychain group (re-signed install) the widgets fall back
  to what the app saved. **Activity widget** (`TrueNASActivity` / `ActivityWidgetProvider`, small
  and medium on iOS): `apps` (`{updates, summary}`, from `app.query`'s
  `upgrade_available`; `_apps` in `home_widget_data.dart`, `WidgetShape.apps`)
  and `jobs.items` (`{kind, title, percent, detail}` for scrubs, cloud syncs
  and cloud backups, at most 3; from `core.get_jobs` filtered to
  WAITING/RUNNING; `_jobItems`, `WidgetShape.jobs`). Either is null when the
  server could not be asked, and keep the Dart and Swift shaping in step. New
  widgets must be added to `_iosKinds`/`_androidProviders`, the iOS bundle, the
  manifest and `WidgetConfigActivity`'s provider list. The labels `appsNone`,
  `appsUpdatesOne/Many`, `idle`, `jobScrub`, `jobCloudSync`, `jobCloudBackup`,
  `jobWaiting` are in `homeWidgetLabels`. Untested on a real phone
  as of writing: check the
  widget refreshes with the app closed, over Tailscale, and the pinned
  certificate case.
- Siri and Shortcuts (iOS 16+, `ios/Runner/ShortcutIntents.swift`): App Intents
  `StartAppIntent`, `StopAppIntent`, `RestartAppIntent` (`app.start/stop/redeploy`)
  and `RunCloudSyncIntent` (`cloudsync.sync`), with `AppShortcutsProvider`
  phrases, in the **Runner** target (not the widget extension: the app's own
  intent metadata is what Shortcuts reads). They run in the app process but not
  its Flutter engine; they sign in over `Shared/ServerLink.swift` (the Swift
  JSON-RPC client, `WidgetCredentialStore.loadForShortcuts()`, compiled into
  both targets) with the widgets' Keychain credentials. The credentials JSON
  carries `widgets` and `shortcuts` flags (`HomeWidgetPublisher._credentials`;
  setting `siriShortcuts`, default on, iOS only in Settings > Notifications):
  the widget extension ignores them when `widgets` is false, the intents when
  `shortcuts` is false, and the list sync writes them for Shortcuts alone while
  the widgets are off. Entities are `<server id>/<app name or task id>` and
  built from the id alone (no server visit when a shortcut runs); the pickers
  list them live from every saved server. An intent only starts the job and
  says so, it never waits for it. Titles and phrases are English (string
  catalogs would be needed); spoken answers use `ShortcutText.pick` (en/hu).
  New intent files must be added to `Runner.xcodeproj` by hand. Untested on a
  real phone as of writing: check Shortcuts lists the actions, Siri asks for the
  app, Restart asks first, and a wrong-password server says so.
- Android home screen shortcuts (`lib/core/quick_actions/`, `MainActivity.kt`):
  the Android counterpart of the above, but through the app, not around it. A
  pinned launcher shortcut (`ShortcutManagerCompat.requestPinShortcut`, made
  from "Add to home screen" on `AppScreen` and in a cloud sync's menu in
  `ProtectionScreen`, hidden where `canPinQuickActionProvider` is false) carries
  an intent with `serverId`, `kind` (`QuickActionKind`: start/stop/restart app,
  run cloud sync) and `target` (app name or task id), action
  `hu.adrian.truenasmobile.QUICK_ACTION`. `MainActivity` hands it to Dart over
  `hu.adrian.truenasmobile/quick_actions` (`launchAction` once at start,
  `action` from `onNewIntent`); `pendingQuickActionProvider` ->
  `OpenQuickAction` (inside `OpenDefaultServer`, which steps aside) ->
  `ServerScreen(quickAction:)`, which runs `runQuickAction` once connected,
  reusing `runWorkloadAction` so Stop and Restart ask first (with the app lock on,
  Start and a cloud sync ask too, so nothing is sent before unlock). It opens the
  app because the saved servers sit in Android secure storage (a Keystore key)
  that Kotlin cannot read; so there is no headless run and no Quick Settings
  tile (a tile would need a configured target). `TrueNasSession.instanceId`
  names the server for the shortcut. Tests use `FakeQuickActions`
  (`test/support/quick_action_fakes.dart`); the default provider is
  `NoQuickActions`, `main` overrides it on Android. Untested on a real phone as
  of writing: check the launcher's pin prompt, a tap with the app closed and
  open, and that a stale shortcut (server or task removed) says so.
- SMB shares (`SharingApi`): 25.10 replaced presets with `purpose` + `options`.
  Edits send only `comment`, `enabled`, `readonly` (`ro` on 25.04) and
  `browsable`, which both accept. A new share can pick a purpose where
  `sharing.smb.presets` lists `TIMEMACHINE_SHARE` (25.04's presets have other
  names), sent as `{purpose, options: {}}`; the default purpose sends neither.
  `EXTERNAL_SHARE` and `LEGACY_SHARE` are not offered. Unconfirmed on a real NAS.
- History charts (`lib/core/api/reporting_api.dart`, `lib/features/reporting/`):
  `ReportingApi` reads netdata reporting, `reporting.netdata_graphs` +
  `reporting.netdata_get_data` (25.04) or `reporting.graphs` + `reporting.get_data`
  (newer), picked from `core.get_methods`. `get_data` takes
  `[[{name, identifier}], {unit: HOUR|DAY|WEEK|MONTH}]` and answers per graph
  with `legend` (first entry `time`) and `data` rows `[seconds, v1, v2...]`.
  Units come from the graph's `vertical_label` (`bytesPerUnit`): network is
  kilobits per second (sent may be negative), ARC mebibytes; the fallbacks
  match that. `cpu` lists the total (`cpu`) and then each core (`cpu0`...),
  with no `idle`, so usage is the `cpu` column. Every
  interface and disk is fetched in one request, so the pickers switch without
  asking again; the busiest interface and hottest disk are the default. The
  entry is a row in the dashboard's gauges card, shown when
  `ReportingApi.isAvailable`. Fake server: `reporting`, `failingGraphs`,
  `hiddenGraphs`, `sampleReportingData`. The exact data shape on a real
  server (legend names, `arcsize` columns) is unconfirmed: check it on a NAS.
- Error log (`lib/core/logging/`, `lib/features/settings/log_screen.dart`):
  `AppLog.instance` (a static, like `Haptics.enabled`, so `core/api` can log
  without providers) keeps the newest 500 entries in memory and in
  `app.log` in the app support directory, one JSON line each, so the
  background check's isolate appends to the same file (`attachLogFile`; the
  screen calls `reload` on open). `main` calls `logUncaughtErrors` (FlutterError
  and PlatformDispatcher, chained to the old handlers). Logged today: refused or
  timed-out RPC calls (method and answer only, **never the params**, they carry
  passwords and keys), socket errors, failed connects, rejected sign-ins and
  failed reconnects, failed background checks. Every message and stack goes
  through `redactSecrets` when written; add a pattern there (with a test in
  `log_redaction_test.dart`) rather than logging a secret and hoping. Server
  hosts are kept on purpose. A cancelled prompt or a certificate to confirm is
  not an error. The same line within 5 s is written once. Export: copy
  (clipboard) and share (`LogSharer`, a text file through `share_plus`; tests
  use `FakeLogSharer`, `MemoryLogStore` in `test/support/log_fakes.dart`). Reset
  `AppLog.instance = AppLog()` in tests that assert on entries.
- App logs (`lib/features/workloads/app_logs_screen.dart`, `WorkloadsApi.appLogs`):
  "Logs" in an app's menu and screen follows a container's output without a
  shell. Containers come from `app.container_console_choices` (as for the
  shell), the lines from the `app.container_log_follow:{app_name,
  container_id, tail_lines}` event source through `core.subscribe`; each event
  has `fields.data` (the line, ANSI codes stripped client side) and optionally
  `timestamp`. `subscribe` accepts events named with or without the argument
  suffix, since which one the middleware uses is unconfirmed on a real NAS. A
  reconnect resubscribes and the server resends the tail, so the screen clears
  first. Docker apps have no events API, so there is no separate events view.
  Fake server: `appLogLines`, `pushLogLine`, `logCollectionWithArgs`.
- Wake-on-LAN (`lib/core/wol/wake_on_lan.dart`): optional per server
  (`ServerInstance.wol`, a `WakeOnLanSettings` with MAC, broadcast address and
  port; null until a MAC is entered, and damaged data only loses the feature,
  never the server). `UdpWakeOnLanSender` sends the magic packet three times
  over a broadcast `RawDatagramSocket`; tests override
  `wakeOnLanSenderProvider` with `FakeWakeOnLanSender`
  (`test/support/wol_fakes.dart`). `wakeServer` (power button in the server
  card and on the connect error screen) sends it and shows a snackbar. The form
  can read the MAC from `interface.query` (`state.hardware_link_address`).
  iOS needs the local network permission (`NSLocalNetworkUsageDescription`,
  already set); never promise delivery, a sleeping NAS may ignore it.
  After the packet goes out (server card, or the error screen's Wake up) the
  app opens `ServerScreen(wait: ServerWait.wake)`; a restart from the Updates
  screen or More tab does the same with `ServerWait.restart`
  (`confirmPower` needs the `instanceId`). The screen polls instead of failing
  (`lib/core/session/wait_for_server.dart`): `retryUntilOnline` runs the normal
  `connectToInstance` every 5 s for up to 10 min (`ServerWaitTiming`, which
  tests shorten through `serverWaitTimingProvider`); anything but a refused
  login, a declined prompt or an unsupported version counts as "still
  starting". A restart first waits (up to 90 s, `serverAnswers` probes the
  version endpoint) until the NAS stops answering, so the dying server is not
  taken for the new one. "Stop waiting" and leaving the screen cancel through a
  `WaitToken`, which also cancels the sleeping timer.
- Disk health (`lib/features/storage/disk_screen.dart`, `StorageApi.smartResults`
  and `runSmartTest`): `smart.test.results` filtered on `["disk","=",name]`
  gives `tests` (newest first, `num` 1 is the newest; `status` SUCCESS, RUNNING,
  ABORTED or a failure) and `current_test.progress`; `smart.test.manual_test`
  takes `[[{identifier, type: SHORT|LONG|CONVEYANCE|OFFLINE}]]` (the disk's
  `identifier`) and reports a refusal per disk in `error`, not as an RPC error.
  Both are gated on `core.get_methods`; the screen polls every 10 s while a test
  runs. The exact payloads are written from the middleware source and unconfirmed
  on a real NAS: check them on one. Fake server: `smart`, `smartTests`,
  `smartProgress`, `smartRejection`. **SMART detail** (same screen): `disk.smart_attributes(name)`, gated on
  `core.get_methods` and optional (it may be a private method on some releases,
  and NVMe disks have no ATA table), returns smartctl's table, each row
  `{id, name, value, worst, thresh, when_failed, raw: {value, string}}`; the
  raw count is the first number in `raw.string` (drives pack hours and minutes
  into `raw.value`). `SmartAttributes` reads power-on hours (9), reallocated
  (5), pending (197) and uncorrectable (198) sectors. `smartHealth` gives the
  overall verdict: critical when an attribute is failing now or the newest
  finished self-test failed, warning for bad sectors, a past attribute failure
  or an older failed test. Without the attribute call the card still shows the
  verdict from the log and the power-on hours of the newest test. Shape
  unconfirmed on a real NAS. Fake server: `smartAttributes`,
  `smartAttributeRows`.
- Schedules (`lib/core/models/cron_schedule.dart`, `lib/features/protection/schedule_field.dart`):
  data protection tasks (snapshot, replication, cloud sync, cloud backup, rsync) carry
  `Object? schedule`: a `SnapshotSchedule` preset, a `CronSchedule` (five cron text fields plus the
  optional `begin`/`end` window, which is carried back on save), or null (replication that follows
  its snapshots). `scheduleRequest(schedule, window:)` makes the request object. `ScheduleField`
  is the dropdown (presets, the task's own custom cron, "Custom...") and `showCronEditor` the
  dialog: `CronDraft` reads a cron into the simplest of minutes / hourly / daily / weekly / monthly
  and keeps anything else (`*/7`, ranges, month lists) in the advanced mode as typed;
  `CronField.accepts` validates. `cronDescription` turns a cron into words. Unconfirmed on a real
  NAS: that 25.04 takes lists and steps in every field (it is croniter underneath).
- NVMe-oF (`lib/features/sharing/nvmet_screen.dart`, `nvmet_dialogs.dart`,
  `SharingApi.nvmetConfig` and the `*Nvmet*` calls, 25.10 and newer): the
  subsystem list, then one screen per subsystem with its shared storage
  (`nvmet.namespace.*`), ports (`nvmet.port_subsys.*`, `nvmet.port.create`,
  TCP only) and who may connect (`allow_any_host`, `nvmet.host.*`,
  `nvmet.host_subsys.*`). Every action is gated on its own method in
  `core.get_methods` (`NvmetConfig.can`), which also hides what the user's role
  may not do. Zvols come from `iscsi.extent.disk_choices` (the unused ones;
  without it only files are offered); a file needs a size only when it does not
  exist yet. `nvmet.port.transport_address_choices` lists static addresses
  only, so on DHCP the address is typed. Removing storage never sends
  `remove`, so zvols and files stay; deleting a subsystem sends `force`, which
  drops its namespaces and links. Unused ports and hosts are kept, and RDMA,
  FC, DH-CHAP keys, ANA and `nvmet.global.config` are left to the web UI. The
  payloads are written from the middleware source (`TS-25.10.10`, `TS-27.0.1`)
  and unconfirmed on a real NAS: check the query row shapes (`subsys.id`,
  `port.id`, `host.id`), a DHCP server's address list and a zvol whose name has
  a space. Fake server: `nvmet`, `nvmetReadOnly`, `nvmetRejection`,
  `nvmetAddresses`.
- System updates and power (`SystemApi`, `lib/features/system/updates_screen.dart`,
  `power_actions.dart`): `UpdateInfo` is normalised across `update.status`
  (code `REBOOT_REQUIRED`, `new_version.filesize/changelog`, both optional) and
  `update.check_available`. The Updates screen can install and restart or
  install and restart later (`applyUpdate(reboot: false)`), and shows "Restart
  now" once an update waits for a restart. Reboot and shutdown both go through
  `confirmPower` (More tab and Updates screen). The job's live progress is the
  existing `JobKind.systemUpdate`. Update profile (25.10+): gated on
  `update.profile_choices`, read from `update.config`, set with
  `update.update [{profile}]`, which on 25.04 means "install" instead, so never
  send it without the gate. The choices need the NAS to be online; without them
  only the set profile is shown. Unconfirmed on a real NAS.
- All-servers overview (`lib/core/overview/server_overview.dart`,
  `lib/features/instances/servers_overview_screen.dart`): the grid button in the
  server list's app bar (shown with two or more servers) opens one card per
  saved server with its pools, active alerts and waiting/running jobs.
  `ServerOverviewLoader` signs in with `connectQuietly` (no prompts: a server
  that needs a certificate trust or a 2FA code is shown as "open it once", a
  refused sign-in and an unreachable server have their own text), keeps one
  session per server while the screen is open, and looks again every 30 s, on
  resume and on pull to refresh. Pool health comes from `PoolSummary.condition`,
  shared with the home screen widgets.
- Saved servers, settings and the background check's bookkeeping live in
  `SecureKeyValueStore`: the Keychain on iOS, and on Android a private file of
  the app (`PrivateFileStore`, `files/private_store/`, one file per key so the
  app and the background isolate never overwrite each other, written through a
  temp file and a rename). Android left `flutter_secure_storage` because on a
  rooted LineageOS phone its Keystore key was gone after a restart
  (`Migration failed after algorithm change`, `OAEP_DECODING_ERROR`), which
  took every saved server with it. The trade-off: only Android's app sandbox
  protects the file, not a key, so anyone with root can read the passwords.
  The old storage is read once per key and moved over (`<key>.moved` marks it
  done, the old copy is deleted); if it cannot be read that is an error, not
  "nothing saved", so a transient Keystore failure loses nothing. Writes go to
  the file whatever state the old storage is in, so "Clear" in the servers
  list always works. `resetOnError` stays off on the old storage. A failed
  read is retried 5 times with a growing pause, shown as an error with Try
  again and Clear (`InstancesNotifier`), logged, and a list that could not be
  read is never saved over. Changes to the list run through one queue. The
  file folder and the old plugin files are excluded from Android backups
  (`backup_rules.xml`, `data_extraction_rules.xml`; the plugin keeps its
  wrapped AES key in `FlutterSecureKeyStorage.xml` and its markers in
  `FlutterSecureStorageConfiguration:FlutterSecureStorage.xml`, list all of
  them there). `KeyValueStore.reset()` (`resetOnError: true`, also empties the
  folder) is the last resort when even the file cannot be written.
- Android flavors (`android/app/build.gradle.kts`, `lib/core/distribution.dart`,
  `docs/GOOGLE_PLAY.md`): `github` is the self-updating build (APKs on GitHub
  Releases, `REQUEST_INSTALL_PACKAGES` and the update FileProvider in
  `src/github`, the real `UpdateInstaller.kt`), `play` is the Google Play
  bundle (no permission, no provider, an empty `UpdateInstaller` in `src/play`).
  Google Play forbids an app that installs packages or updates itself, and a
  runtime check would not remove the permission from the manifest, hence a
  flavor. Every Android `flutter run/build` needs `--flavor github|play` (a
  pubspec `default-flavor` would also hit iOS, which has no such scheme).
  Dart sees the flavor as `appFlavor`; `selfUpdateAllowedProvider` is false in
  `play` and hides the update switch and "Check for updates" and skips the
  start-up check; Release notes stay (read from GitHub only when the user opens
  them; the privacy policy says so). Anything new that adds a manifest permission,
  a foreground service or another self-update path needs the same thought;
  `tools/check-play-manifest.sh` (run in CI and in `release.yml`) fails if the
  Play manifest gains a restricted permission. The release workflow builds the
  `github` APKs and `truenas-mobile-<tag>-play.aab`; the same keystore signs
  both and is the Play **upload** key (Google keeps the app signing key).
- Android release APKs must be signed with a fixed key, or Android refuses
  to install one over another ("app not updated"). `release.yml` signs with
  the four `ANDROID_*` secrets; `tools/make-android-keystore.sh` makes them.
  Never generate or commit a signing key without the owner's say-so.
- App updates (`lib/core/updates/`, `lib/features/updates/`) read the public
  GitHub releases API for `ADRIAN3003/truenas-mobile`; nothing else is sent.
  The updater relies on how `release.yml` names things: tags `vX.Y.Z` and
  assets `truenas-mobile-<tag>-<abi>-release.apk` (plus the universal
  `...-release.apk`). Keep those names or change `ReleaseInfo.apkFor` with
  them. It always picks the per-ABI APK: Flutter adds 1000 x ABI to the
  version code of split builds, so a universal APK cannot install over one.
  Installing goes through `MainActivity` (a method channel, a FileProvider on
  the `updates/` cache folder and the `REQUEST_INSTALL_PACKAGES`
  permission); Android's installer verifies the signature, so the fixed
  signing key above is what makes in-app updates possible. The prompt when the app opens
  asks only `releases/latest` (`UpdateChecker.latest`, `UpdateStatusNotifier.checkLatest`);
  the update screen loads the whole list (`releases`) for the notes. Tests fake GitHub
  with `FakeGitHub` and the installer and downloader in
  `test/support/update_fakes.dart`; `updateAutoCheckProvider` is off unless
  `main` turns it on, so widget tests never look for updates by themselves.
- Users and groups (`lib/features/system/users_screen.dart`, `account_editors.dart`,
  `SystemApi.updateUser/updateGroup/shellChoices`): tapping a user or group (or
  Edit in its menu) opens `UserEditor` / `GroupEditor`. Only changed fields are
  sent to `user.update` (`username`, `full_name`, `email`, `password`, `smb`,
  `locked`, `shell`, `sshpubkey`, `group`, `groups`) and `group.update`
  (`name`, `users`, the member user ids). `user.query` gives `group` as an
  object with `id` and `groups` as ids (`LocalUser.primaryGroupId/groupIds`);
  `group.query` `users` are ids too. A built-in account only gets name, email,
  password, shell and key (the middleware refuses the rest) and a built-in group
  only its members. Group members that are system accounts stay in the set when
  saving even though the list hides them. Shells come from the optional
  `user.shell_choices` (gated on `core.get_methods`). Payloads are written from
  the middleware source and unconfirmed on a real NAS. Fake server: `shellChoices`.
  "One-time password" in a user's menu (`auth.generate_onetime_password
  [{username}]`, in the source since 25.04, gated on `core.get_methods`) shows
  the answer once in `SecretDialog`; hidden for locked and key-only accounts and
  for system accounts other than root. Unconfirmed on a real NAS.
- Store rating prompt (`lib/core/review/`): only the builds from a store ask
  (`installedFromStore`: the `play` flavor and `APP_STORE=true`; `main`
  overrides `reviewServiceProvider` there, it is null everywhere else). The
  sheet is the store's own (`in_app_review`), which decides whether it shows
  and never says what happened. `ReviewService` asks after a server was opened
  on 5 different days over at least a week, then once per app version, 120 days
  apart, 3 times in all (`review.v1`). `ServerScreen` asks only in a calm
  moment: 20 s after connecting (`reviewDelayProvider`), dashboard in front,
  app resumed, no running job, no critical alert, and not when it was opened
  from a notification or a shortcut. Store rules: never a question or a button
  of our own before the sheet (a future "Rate the app" row must open the store
  listing instead). Tests: `FakeReviewPrompter`.
- Object storage and WebShare (27; `lib/core/api/s3_api.dart`,
  `webshare_api.dart`, `lib/features/sharing/s3_screen.dart`,
  `s3_dialogs.dart`, `webshare_screen.dart`): the two rows in the Shares tab
  are gated on `sharing.s3.query` and `sharing.webshare.query`, so 25.04 and
  25.10 never see them. S3: `sharing.s3.create/update/delete` (delete leaves the
  dataset and objects), `s3.accesskey.query/create/update/delete` (the secret
  comes back from `create` only), `s3.config` (read only, to say where it
  listens; none listed is port 9000 HTTP). Nothing has to be configured before
  the `s3` service can start. A new bucket makes `<parent>/<name>` (it must not
  exist, and no writable share or task may reach it); the `DATASET` layout
  serves an existing one read-only. Updates send only changed fields, so grants
  set in the web UI are kept (the app does not edit them). WebShare:
  `sharing.webshare.create/update/delete`; an account needs the `webshare` flag
  (user editor) to sign in. `truenas.entitlements.check` (`core/api/entitlements.dart`)
  asks about `WEBSHARE` and `S3_VERSIONING` and the server's sentence is shown;
  without the licence a share can still be turned off or deleted. Outside
  TrueNAS hardware the WebShare service also refuses to start until TrueNAS
  Connect is set up (the start error says so). Written from the `TS-27.0.1`
  source and unconfirmed on a real NAS: every payload, that `service.query`
  lists `s3` and `webshare`, and the licence answers. Fake server (with `v27`):
  `s3Buckets`, `s3Keys`, `s3Listeners`, `webshares`, `unlicensed`.
- App ID `hu.adrian.truenasmobile` on both platforms. MIT licence.
- Branch names are descriptive kebab-case, e.g. `claude/shell-reverse-proxy`.
- PRs follow `.github/pull_request_template.md`. The owner merges as soon as
  CI is green unless told otherwise.
