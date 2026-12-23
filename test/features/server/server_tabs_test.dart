import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/notifications/background_alerts.dart';
import 'package:truenas_mobile/core/session/truenas_session.dart';
import 'package:truenas_mobile/core/settings/app_settings.dart';
import 'package:truenas_mobile/core/settings/settings_provider.dart';
import 'package:truenas_mobile/features/server/alerts_tab.dart';
import 'package:truenas_mobile/features/server/dashboard_tab.dart';
import 'package:truenas_mobile/features/server/jobs_tab.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';
import 'package:truenas_mobile/shared/theme.dart';
import 'package:truenas_mobile/shared/ui.dart';
import 'package:truenas_mobile/features/storage/storage_helpers.dart';

import '../../support/alert_fakes.dart';
import '../../support/fake_truenas_server.dart';
import '../../support/memory_store.dart';

/// The "more" menu beside each alert.
final alertMenus = find.byWidgetPredicate((w) => w is PopupMenuButton);

void main() {
  late FakeTrueNasServer server;
  late TrueNasSession session;

  Widget wrap(Widget child, {List<Override> overrides = const []}) =>
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      );

  /// Lets real socket traffic happen, then rebuilds.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  // Widget tests replace HttpClient with a fake that answers 400; these
  // tests talk to a real local fake server instead.
  setUp(() => HttpOverrides.global = null);

  Future<void> connect(WidgetTester tester) async {
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      final (s, _) = await connectToInstance(
        ServerInstance(
          id: '1',
          name: 'Home',
          url: 'http://127.0.0.1:${server.port}',
          authMethod: AuthMethod.password,
          username: 'truenas_admin',
          secret: 'secret',
        ),
        confirmCertificate: (_) async => false,
        askOtp: () async => null,
      );
      session = s;
    });
  }

  Future<void> disconnect(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await session.close();
      await server.close();
    });
  }

  testWidgets('dashboard shows live stats, pools and alerts', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(
        DashboardTab(
          session: session,
          info: const {
            'hostname': 'nas',
            'version': '25.10.7',
            'uptime_seconds': 93600,
          },
          onOpenAlerts: () {},
        ),
      ),
    );
    await settle(tester);
    // The gauges count up to their value.
    await tester.pump(gaugeDuration);

    expect(find.text('nas'), findsOneWidget);
    expect(find.text('24%'), findsOneWidget);
    expect(find.text('41 °C'), findsOneWidget);
    expect(find.text('12.0 GiB of 32.0 GiB'), findsOneWidget);
    // Health comes first: alerts and pools above the live numbers.
    expect(find.text('1 critical'), findsOneWidget);
    expect(find.text('tank'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1.0 Mb/s'), 200);
    expect(find.text('In'), findsOneWidget);
    // The header may cut the uptime off; the System card has it whole.
    await tester.scrollUntilVisible(find.text('Uptime'), 200);
    expect(find.widgetWithText(InfoRow, '1d 2h 0m'), findsOneWidget);
    expect(
      server.subscriptions,
      containsAll(['reporting.realtime', 'alert.list']),
    );
    await disconnect(tester);
  });

  testWidgets('a failed pool query is not shown as "No pools"', (tester) async {
    await connect(tester);
    server.failingPools = true;
    await tester.pumpWidget(
      wrap(
        DashboardTab(
          session: session,
          info: const {'hostname': 'nas', 'version': '25.10.7'},
          onOpenAlerts: () {},
        ),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Try again'), 200);

    expect(find.text('No pools'), findsNothing);
    expect(find.textContaining("Couldn't load the pools"), findsOneWidget);

    // Retrying once the server answers again shows the pools.
    server.failingPools = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('tank'), 200);
    expect(find.text('tank'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('refused live statistics are explained, not waited for', (
    tester,
  ) async {
    await connect(tester);
    server.failingRealtime = true;
    await tester.pumpWidget(
      wrap(
        DashboardTab(
          session: session,
          info: const {'hostname': 'nas', 'version': '25.10.7'},
          onOpenAlerts: () {},
        ),
      ),
    );
    await settle(tester);

    expect(find.text('Waiting for live data…'), findsNothing);
    expect(find.textContaining("Couldn't get live data"), findsOneWidget);
    expect(find.textContaining('[EACCES] Not allowed'), findsOneWidget);

    // Pulling down asks again once the server allows it.
    server.failingRealtime = false;
    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    // The indicator needs a few frames before it starts the refresh.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await settle(tester);
    await tester.pump(gaugeDuration);
    expect(find.textContaining("Couldn't get live data"), findsNothing);
    expect(find.text('24%'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('a degraded pool is yellow on the dashboard', (tester) async {
    await connect(tester);
    server.pools = [
      {...samplePool, 'status': 'DEGRADED', 'healthy': false},
    ];
    await tester.pumpWidget(
      wrap(
        DashboardTab(
          session: session,
          info: const {'hostname': 'nas', 'version': '25.10.7'},
          onOpenAlerts: () {},
        ),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(find.text('DEGRADED'), 200);
    final pill = tester.widget<StatusPill>(
      find.widgetWithText(StatusPill, 'DEGRADED'),
    );
    expect(pill.tone, StatusTone.warning);
    await disconnect(tester);
  });

  testWidgets('alerts can be dismissed and restored', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);

    expect(find.text('Pool tank state is DEGRADED'), findsOneWidget);
    // The only control beside an alert is its menu; no text button.
    expect(find.text('Dismiss'), findsNothing);
    expect(alertMenus, findsNWidgets(2));

    await tester.tap(alertMenus.first);
    await tester.pumpAndSettle();
    expect(find.text('Restore'), findsNothing);
    await tester.tap(find.text('Dismiss'));
    await settle(tester);
    expect(server.alerts.first['dismissed'], isTrue);
    expect(find.text('No active alerts'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('an alert can be swiped away and brought back', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);

    await tester.drag(
      find.text('Pool tank state is DEGRADED'),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(server.alerts.first['dismissed'], isTrue);
    expect(find.text('Alert dismissed'), findsOneWidget);
    expect(find.text('No active alerts'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(server.alerts.first['dismissed'], isFalse);
    expect(find.text('No active alerts'), findsNothing);
    await disconnect(tester);
  });

  /// Swipes the first alert away, which shows the snackbar with Undo.
  Future<void> swipeAway(WidgetTester tester) async {
    await tester.drag(
      find.text('Pool tank state is DEGRADED'),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Alert dismissed'), findsOneWidget);
  }

  testWidgets('the Undo snackbar of an alert closes by itself', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);
    await swipeAway(tester);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Alert dismissed'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('Undo still works after leaving the alerts', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);
    await swipeAway(tester);

    await tester.pumpWidget(wrap(const SizedBox()));
    await tester.tap(find.text('Undo'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(server.alerts.first['dismissed'], isFalse);
    await disconnect(tester);
  });

  testWidgets('a failed Undo after leaving the alerts says so', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);
    await swipeAway(tester);

    await tester.pumpWidget(wrap(const SizedBox()));
    await tester.runAsync(session.close);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Connection is closed'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('a kind of alert can be muted and unmuted', (tester) async {
    await connect(tester);
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(MemoryStore()),
        ),
        alertNotificationServiceProvider.overrideWithValue(
          AlertNotificationService(
            scheduler: FakeBackgroundScheduler(),
            notifier: FakeAlertNotifier(),
            store: MemoryStore(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AlertsTab(session: session)),
        ),
      ),
    );
    await settle(tester);

    await tester.tap(alertMenus.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Don't notify for this type"));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).mutedAlertKinds, {'PoolStatus'});
    expect(find.textContaining('No more notifications'), findsOneWidget);

    await tester.tap(alertMenus.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notify for this type again'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).mutedAlertKinds, isEmpty);
    await disconnect(tester);
  });

  testWidgets('there is no mute entry where alerts do not notify', (
    tester,
  ) async {
    await connect(tester);
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);
    await tester.tap(alertMenus.first);
    await tester.pumpAndSettle();
    expect(find.text('Dismiss'), findsOneWidget);
    expect(find.text("Don't notify for this type"), findsNothing);
    await disconnect(tester);
  });

  testWidgets('a long alert folds and opens on tap', (tester) async {
    await connect(tester);
    server.alerts.first['formatted'] = List.filled(
      30,
      'Disk ST4000VN008 is DEGRADED.',
    ).join(' ');
    await tester.pumpWidget(wrap(AlertsTab(session: session)));
    await settle(tester);

    expect(find.text('Show more'), findsOneWidget);
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text('Show less'), findsOneWidget);
    // Tapping the message itself folds it again.
    await tester.tap(find.textContaining('Disk ST4000VN008').first);
    await tester.pumpAndSettle();
    expect(find.text('Show more'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('jobs show running progress with an abort button', (
    tester,
  ) async {
    await connect(tester);
    await tester.pumpWidget(wrap(JobsTab(session: session)));
    await settle(tester);

    expect(find.text('Scrub · tank'), findsOneWidget);
    expect(find.text('Scrubbing'), findsOneWidget);
    expect(find.byTooltip('Abort'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('running jobs are listed before finished ones', (tester) async {
    await connect(tester);
    // The server lists the newer finished job first.
    server.jobs.add({
      'id': 8,
      'method': 'cronjob.run',
      'state': 'SUCCESS',
      'progress': {'percent': 100, 'description': ''},
      'abortable': false,
      'time_started': {r'$date': 1760000100000},
    });
    await tester.pumpWidget(wrap(JobsTab(session: session)));
    await settle(tester);
    expect(
      tester.getTopLeft(find.text('Scrub · tank')).dy,
      lessThan(tester.getTopLeft(find.text('cronjob.run')).dy),
    );
    await disconnect(tester);
  });

  testWidgets('the Undo of a hidden job type outlives the list', (
    tester,
  ) async {
    await connect(tester);
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(MemoryStore()),
        ),
      ],
    );
    addTearDown(container.dispose);
    Widget app(Widget body) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: body),
      ),
    );
    Future<void> hide() async {
      await tester.tap(find.byType(PopupMenuButton<bool>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide this type of job'));
      await tester.pumpAndSettle();
      await settle(tester);
      expect(find.text('Undo'), findsOneWidget);
    }

    await tester.pumpWidget(app(JobsTab(session: session)));
    await settle(tester);
    await hide();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);

    container
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(hiddenJobMethods: {}));
    await settle(tester);
    await hide();
    await tester.pumpWidget(app(const SizedBox()));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).hiddenJobMethods, isEmpty);
    await disconnect(tester);
  });

  testWidgets('a job type can be hidden from the list and shown again', (
    tester,
  ) async {
    await connect(tester);
    server.jobs.add({
      'id': 8,
      'method': 'cronjob.run',
      'state': 'SUCCESS',
      'progress': {'percent': 100, 'description': ''},
      'abortable': false,
      'time_started': {r'$date': 1760000100000},
    });
    await tester.pumpWidget(
      wrap(
        JobsTab(session: session),
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(MemoryStore()),
          ),
        ],
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(JobsTab)),
    );
    expect(find.text('cronjob.run'), findsOneWidget);
    expect(find.text('Scrub · tank'), findsOneWidget);
    expect(find.text('Hidden job types'), findsNothing);

    // The menu on the cron job (below the running scrub) hides its type.
    await tester.tap(find.byType(PopupMenuButton<bool>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide this type of job'));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(container.read(settingsProvider).hiddenJobMethods, {'cronjob.run'});
    expect(find.text('cronjob.run'), findsNothing);
    expect(find.text('Scrub · tank'), findsOneWidget);
    expect(find.text('Hidden job types'), findsOneWidget);

    // A new job of that type does not show up either.
    server.pushEvent('core.get_jobs', 'added', {
      'id': 9,
      'method': 'cronjob.run',
      'state': 'RUNNING',
    });
    await settle(tester);
    expect(find.text('cronjob.run'), findsNothing);

    // The list of hidden types brings it back.
    await tester.tap(find.text('Hidden job types'));
    await tester.pumpAndSettle();
    expect(find.text('cronjob.run'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).hiddenJobMethods, isEmpty);
    expect(find.textContaining('No job types are hidden'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.text('cronjob.run'), findsOneWidget);
    expect(find.text('Hidden job types'), findsNothing);
    await disconnect(tester);
  });
}
