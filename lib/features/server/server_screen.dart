import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/instances/instances_provider.dart';
import '../../core/instances/server_instance.dart';
import '../../core/jobs/job_monitor.dart';
import '../../core/jobs/job_tracker.dart';
import '../../core/jobs/live_progress.dart';
import '../../core/models/alert.dart';
import '../../core/quick_actions/quick_actions.dart';
import '../../core/review/review_service.dart';
import '../../core/settings/settings_provider.dart';
import '../../core/session/truenas_session.dart';
import '../../core/session/wait_for_server.dart';
import '../../core/widgets/home_widget_sync.dart';
import '../../core/widgets/home_widgets.dart';
import '../../core/notifications/background_alerts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/connect_dialogs.dart';
import '../../shared/glass.dart';
import '../../shared/haptics.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../instances/wake_server.dart';
import '../jobs/job_gauge_button.dart';
import '../jobs/job_progress_banner.dart';
import '../jobs/job_texts.dart';
import '../sharing/shares_tab.dart';
import '../storage/storage_tab.dart';
import '../workloads/apps_tab.dart';
import '../settings/settings_screen.dart';
import 'dashboard_tab.dart';
import 'more_tab.dart';
import 'run_quick_action.dart';

/// Window width from which the server screen uses a navigation rail.
const railBreakpoint = 600.0;

/// Connects to one saved server and shows its overview.
class ServerScreen extends ConsumerStatefulWidget {
  const ServerScreen(
    this.instanceId, {
    super.key,
    this.openAlertsOnStart = false,
    this.quickAction,
    this.wait = ServerWait.none,
  });

  final String instanceId;

  /// Waits for the server to answer before connecting, instead of failing
  /// while it starts: it was just woken up or told to restart.
  final ServerWait wait;

  /// Opens the alerts list as soon as the server is connected (the user
  /// tapped an alert notification).
  final bool openAlertsOnStart;

  /// What a home screen shortcut asked for, run as soon as the server is
  /// connected.
  final QuickAction? quickAction;

  @override
  ConsumerState<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends ConsumerState<ServerScreen>
    with WidgetsBindingObserver {
  TrueNasSession? _session;
  JobMonitor? _jobs;
  HomeWidgetSync? _widgets;
  Map<String, dynamic>? _info;
  Object? _error;
  var _tab = 0;

  /// One scroll controller per tab, so tapping the open tab again can take
  /// its list back to the top.
  final _scrolls = List.generate(5, (_) => ScrollController());

  /// How tall the floating job card is, so lists can end above it.
  final _jobsHeight = ValueNotifier<double>(0);
  var _openedAlerts = false;
  var _ranQuickAction = false;

  /// Ends the wait for the server of the connection attempt in progress.
  WaitToken? _token;

  /// What the wait is on right now; null when it is not waiting.
  _WaitPhase? _phase;

  /// Apps with an update, shown as a badge on the Apps tab. The tab reports it
  /// when it loads; this keeps it current while that tab is not open.
  var _appUpdates = 0;
  Timer? _appUpdateTimer;

  /// Runs out once the dashboard of a connected server has been up a while.
  Timer? _reviewTimer;

  ServerInstance? get _instance => ref
      .read(instancesProvider)
      .value
      ?.where((e) => e.id == widget.instanceId)
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _connect(wait: widget.wait),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The phone may have closed the socket while the app was away; reconnect
    // now rather than on the next tap, so live data resumes by itself.
    if (state == AppLifecycleState.resumed) {
      // A failed attempt is retried by the next call.
      _session?.ensureAlive().catchError((_) {}).whenComplete(() {
        _jobs?.refresh();
        _widgets?.refresh();
        _refreshAppUpdates();
      });
    } else if (state == AppLifecycleState.paused) {
      // The widgets show what the app saw last, so save it as it is left.
      _widgets?.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appUpdateTimer?.cancel();
    _reviewTimer?.cancel();
    _token?.cancel();
    _jobs?.dispose();
    _widgets?.dispose();
    _session?.close();
    for (final controller in _scrolls) {
      controller.dispose();
    }
    _jobsHeight.dispose();
    super.dispose();
  }

  void _setAppUpdates(int count) {
    if (mounted && count != _appUpdates) setState(() => _appUpdates = count);
  }

  /// Counts the apps with an update. Not being able to ask (the server is out
  /// of reach, or has no apps) leaves the badge as it was.
  Future<void> _refreshAppUpdates() async {
    final session = _session;
    if (session == null) return;
    try {
      final apps = await session.workloads.apps();
      if (session == _session) {
        _setAppUpdates(apps.where((a) => a.upgradeAvailable).length);
      }
    } catch (_) {}
  }

  /// Stops waiting for the server and shows the way to try again.
  void _stopWaiting() {
    _token?.cancel();
    setState(() {
      _phase = null;
      _error = const ConnectCancelled();
    });
  }

  /// Connects to [instance]. With [wait] it first waits for the server to
  /// start answering, which can take minutes after a wake-up or a restart.
  Future<(TrueNasSession, ServerInstance)> _open(
    ServerInstance instance,
    ServerWait wait,
    WaitToken token,
  ) {
    Future<(TrueNasSession, ServerInstance)> attempt() => connectToInstance(
      instance,
      confirmCertificate: (cert) => confirmCertificateDialog(context, cert),
      askOtp: () => askOtpDialog(context),
    );
    if (wait == ServerWait.none) return attempt();
    final timing = ref.read(serverWaitTimingProvider);
    return () async {
      if (wait == ServerWait.restart) {
        // It answers for a moment after the command; that is not it coming
        // back.
        setState(() => _phase = _WaitPhase.shuttingDown);
        await waitUntilDown(
          () => serverAnswers(instance),
          token: token,
          interval: timing.downInterval,
          limit: timing.downLimit,
        );
      }
      if (mounted && !token.cancelled) {
        setState(() => _phase = _WaitPhase.starting);
      }
      return retryUntilOnline(
        attempt,
        token: token,
        interval: timing.interval,
        timeout: timing.timeout,
      );
    }();
  }

  Future<void> _connect({ServerWait wait = ServerWait.none}) async {
    final instance = _instance;
    if (instance == null) return;
    _token?.cancel();
    final token = _token = WaitToken();
    final previous = _session;
    _session = null;
    _appUpdateTimer?.cancel();
    _reviewTimer?.cancel();
    _appUpdates = 0;
    final previousJobs = _jobs;
    _jobs = null;
    _widgets?.dispose();
    _widgets = null;
    await previousJobs?.dispose();
    await previous?.close();
    if (!mounted || token.cancelled) return;
    setState(() {
      _error = null;
      _info = null;
      _phase = null;
    });
    try {
      final (session, updated) = await _open(instance, wait, token);
      if (!mounted || token.cancelled) {
        await session.close();
        return;
      }
      _phase = null;
      _session = session;
      _appUpdateTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => _refreshAppUpdates(),
      );
      _jobs = JobMonitor(
        source: SessionJobSource(session),
        progress: ref.read(liveProgressProvider),
        instanceId: instance.id,
        serverName: () => _instance?.name ?? instance.name,
        texts: () => AppLocalizations.of(context).jobTexts,
        lockScreen: ref.read(settingsProvider).liveJobs,
      )..start();
      if (ref.read(settingsProvider).homeWidgets) {
        _widgets = HomeWidgetSync(
          publisher: ref.read(homeWidgetPublisherProvider),
          session: session,
          server: () => _instance ?? instance,
          servers: () => ref.read(instancesProvider).value ?? [instance],
          locale: () => Localizations.localeOf(context),
          chosenDefault: () => ref.read(settingsProvider).defaultServerId,
        )..start();
        // A widget added since the app started gets its background refresh
        // from now on.
        unawaited(
          ref
              .read(alertNotificationServiceProvider)
              .resume(ref.read(settingsProvider)),
        );
      }
      if (updated.pinnedFingerprint != instance.pinnedFingerprint ||
          updated.lastApiVersion != instance.lastApiVersion) {
        // Remembering the pin is a courtesy; failing to save it must not
        // fail a connection that worked.
        await ref
            .read(instancesProvider.notifier)
            .upsert(updated)
            .catchError((_) {});
      }
      final info = await session.systemInfo();
      if (!mounted) return;
      setState(() => _info = info);
      _planReview(session);
      if (widget.openAlertsOnStart && !_openedAlerts) {
        _openedAlerts = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) openAlerts(context, session);
        });
      }
      if (widget.quickAction case final action? when !_ranQuickAction) {
        _ranQuickAction = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          runQuickAction(
            context,
            session,
            action,
            appLock: ref.read(settingsProvider).appLock,
          );
        });
      }
    } catch (error) {
      if (mounted && !token.cancelled) {
        setState(() {
          _phase = null;
          _error = error;
        });
      }
    }
  }

  /// Counts this use of the app and, in the store builds, may later ask for a
  /// rating. Not when the server was opened to do something (a tapped
  /// notification, a home screen shortcut).
  void _planReview(TrueNasSession session) {
    final review = ref.read(reviewServiceProvider);
    if (review == null) return;
    unawaited(review.recordUse());
    if (widget.openAlertsOnStart || widget.quickAction != null) return;
    _reviewTimer = Timer(
      ref.read(reviewDelayProvider),
      () => _askForReview(review, session),
    );
  }

  /// Asks only in a calm moment: the dashboard in front, no job running and
  /// nothing critical. Otherwise another visit will do.
  Future<void> _askForReview(
    ReviewService review,
    TrueNasSession session,
  ) async {
    bool calm() {
      if (!mounted || session != _session || _tab != 0) return false;
      // A pushed screen or an open dialog covers this one.
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != null && state != AppLifecycleState.resumed) return false;
      return !(_jobs?.tracker.snapshot.hasActive ?? false);
    }

    if (!calm()) return;
    try {
      final alerts = await session.alerts();
      if (alerts.any(
        (a) => !a.dismissed && a.level.severity == AlertSeverity.critical,
      )) {
        return;
      }
    } catch (_) {
      return;
    }
    if (calm()) await review.askIfDue();
  }

  /// Asks before closing an open server, whose shells and live views end with
  /// it. Going back from the connecting or error screen needs no question.
  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final leave = await confirmAction(
      context,
      title: l10n.leaveServerTitle(_instance?.name ?? ''),
      body: l10n.leaveServerBody,
      confirmLabel: l10n.leaveServerConfirm,
      cancelLabel: l10n.leaveServerStay,
    );
    if (leave && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:
        !ref.watch(settingsProvider).confirmLeave ||
        _session == null ||
        _info == null,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _confirmLeave();
    },
    child: _screen(context),
  );

  /// The app's settings, one tap away from any screen of the server.
  List<Widget> _actions() => [
    if (_jobs != null && _session != null)
      JobGaugeButton(
        tracker: _jobs!.tracker,
        onOpen: () => openJobs(context, _session!),
      ),
    IconButton(
      tooltip: AppLocalizations.of(context).settingsTitle,
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      ),
      icon: const Icon(Icons.settings_outlined),
    ),
    const SizedBox(width: 4),
  ];

  /// The floating job card, which reports its height as it comes and goes.
  Widget _jobsCard(JobMonitor jobs, TrueNasSession session) => _ReportHeight(
    onHeight: (height) {
      if (mounted) _jobsHeight.value = height;
    },
    child: JobProgressBanner(
      tracker: jobs.tracker,
      onOpen: () => openJobs(context, session),
    ),
  );

  /// [body] told how much of its bottom the chrome and the job card cover,
  /// so the end of a list can be scrolled out from under them.
  Widget _insetBody(Widget body, EdgeInsets chrome) =>
      ValueListenableBuilder<double>(
        valueListenable: _jobsHeight,
        child: body,
        builder: (context, height, child) => ChromeInsets(
          insets: chrome + EdgeInsets.only(bottom: height),
          child: child!,
        ),
      );

  /// [content] with the running jobs floating over its bottom edge.
  Widget _withJobs(Widget content, TrueNasSession session, double bottom) {
    final jobs = _jobs;
    if (jobs == null) return content;
    return Stack(
      children: [
        _insetBody(content, EdgeInsets.zero),
        Positioned(
          left: 12,
          right: 12,
          bottom: bottom,
          child: _jobsCard(jobs, session),
        ),
      ],
    );
  }

  /// Takes the open tab's list back to the top.
  void _scrollToTop(int tab) {
    final controller = _scrolls[tab];
    if (!controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _screen(BuildContext context) {
    ref.listen(
      settingsProvider.select((s) => s.liveJobs),
      (_, on) => _jobs?.setLockScreen(on),
    );
    final l10n = AppLocalizations.of(context);
    final instance = _instance;
    final session = _session;
    final info = _info;
    if (session != null && info != null) {
      final destinations = [
        (
          Icons.space_dashboard_outlined,
          Icons.space_dashboard_rounded,
          l10n.tabDashboard,
        ),
        (Icons.storage_outlined, Icons.storage_rounded, l10n.tabStorage),
        (
          Icons.folder_shared_outlined,
          Icons.folder_shared_rounded,
          l10n.tabSharesShort,
        ),
        (Icons.widgets_outlined, Icons.widgets_rounded, l10n.tabApps),
        (Icons.more_horiz_rounded, Icons.more_horiz_rounded, l10n.tabMore),
      ];
      final tabs = <Widget>[
        DashboardTab(
          session: session,
          info: info,
          onOpenAlerts: () => openAlerts(context, session),
        ),
        StorageTab(session: session),
        SharesTab(session: session),
        AppsTab(session: session, onUpdateCount: _setAppUpdates),
        MoreTab(
          session: session,
          instanceId: widget.instanceId,
          serverName: instance?.name ?? '',
        ),
      ];
      final body = IndexedStack(
        index: _tab,
        children: [
          for (final (i, tab) in tabs.indexed)
            PrimaryScrollController(controller: _scrolls[i], child: tab),
        ],
      );
      // The scaffold uses the open tab's controller, for the iOS tap on the
      // status bar.
      Widget scrolling(Widget scaffold) =>
          PrimaryScrollController(controller: _scrolls[_tab], child: scaffold);
      const appsTab = 3;
      // The count of apps with an update, on the Apps tab's icon.
      Widget badged(int index, IconData icon) => index == appsTab
          ? Badge.count(
              count: _appUpdates,
              isLabelVisible: _appUpdates > 0,
              child: Icon(icon),
            )
          : Icon(icon);
      void select(int index) {
        if (index == _tab) {
          _scrollToTop(index);
          return;
        }
        Haptics.selection();
        setState(() => _tab = index);
      }

      final width = MediaQuery.sizeOf(context).width;
      // Tablets and landscape phones get a side rail instead of a bottom bar.
      if (width >= railBreakpoint) {
        return scrolling(
          Scaffold(
            appBar: AppBar(
              title: Text(instance?.name ?? ''),
              actions: _actions(),
            ),
            body: SafeArea(
              top: false,
              child: Row(
                children: [
                  NavigationRail(
                    // A phone on its side is too short for five destinations.
                    scrollable: true,
                    selectedIndex: _tab,
                    onDestinationSelected: select,
                    extended: width >= 1200,
                    labelType: width >= 1200
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    destinations: [
                      for (final (i, (icon, selected, label))
                          in destinations.indexed)
                        NavigationRailDestination(
                          icon: badged(i, icon),
                          selectedIcon: badged(i, selected),
                          label: Text(label),
                        ),
                    ],
                  ),
                  VerticalDivider(
                    width: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  Expanded(child: _withJobs(body, session, 12)),
                ],
              ),
            ),
          ),
        );
      }
      if (useGlassChrome(context)) {
        // iOS: content scrolls under a transparent top bar and a floating
        // liquid glass tab bar.
        final insets = glassChromeInsets(context);
        return scrolling(
          Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              title: Text(instance?.name ?? ''),
              actions: _actions(),
              backgroundColor: Colors.transparent,
            ),
            body: Stack(
              children: [
                _insetBody(body, insets),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: insets.bottom - 4,
                  child: _jobs == null
                      ? const SizedBox.shrink()
                      : _jobsCard(_jobs!, session),
                ),
                GlassTopEdge(height: insets.top - 8),
                GlassTabBar(
                  destinations: destinations,
                  badges: {appsTab: _appUpdates},
                  selectedIndex: _tab,
                  onSelected: select,
                ),
              ],
            ),
          ),
        );
      }
      return scrolling(
        Scaffold(
          appBar: AppBar(
            title: Text(instance?.name ?? ''),
            actions: _actions(),
          ),
          body: _withJobs(body, session, 12),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            // Past this the labels break mid-word; a long press still shows
            // the name large.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1,
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: select,
                destinations: [
                  for (final (i, (icon, selected, label))
                      in destinations.indexed)
                    NavigationDestination(
                      icon: badged(i, icon),
                      selectedIcon: badged(i, selected),
                      label: label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(instance?.name ?? ''), actions: _actions()),
      body: _error != null
          ? _ErrorState(
              message: describeConnectError(l10n, _error!),
              onRetry: _connect,
              onWake: instance?.wol == null
                  ? null
                  : () async {
                      if (await wakeServer(context, ref, instance!)) {
                        _connect(wait: ServerWait.wake);
                      }
                    },
            )
          : _phase != null
          ? _WaitingState(
              phase: _phase!,
              serverName: instance?.name ?? '',
              onStop: _stopWaiting,
            )
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator.adaptive(),
                  const SizedBox(height: 16),
                  Text(l10n.connecting),
                ],
              ),
            ),
    );
  }
}

/// Tells the height of [child] after each layout that changes it.
class _ReportHeight extends SingleChildRenderObjectWidget {
  const _ReportHeight({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReportHeight renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderReportHeight extends RenderProxyBox {
  _RenderReportHeight(this.onHeight);

  ValueChanged<double> onHeight;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _height) return;
    _height = height;
    // Reporting rebuilds widgets, which cannot happen during layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

enum _WaitPhase { shuttingDown, starting }

/// Shown while the app waits for a server that is starting or restarting.
class _WaitingState extends StatelessWidget {
  const _WaitingState({
    required this.phase,
    required this.serverName,
    required this.onStop,
  });

  final _WaitPhase phase;
  final String serverName;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator.adaptive(),
            const SizedBox(height: 16),
            Text(
              phase == _WaitPhase.shuttingDown
                  ? l10n.waitShuttingDown(serverName)
                  : l10n.waitStarting(serverName),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.waitHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppPalette.of(context).muted,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: onStop, child: Text(l10n.waitStop)),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    this.onWake,
  });

  final String message;
  final VoidCallback onRetry;

  /// Sends the server's magic packet; null when it has no Wake-on-LAN setup.
  final VoidCallback? onWake;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context).retry),
            ),
            if (onWake != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onWake,
                icon: const Icon(Icons.power_settings_new_rounded),
                label: Text(AppLocalizations.of(context).wolWake),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
