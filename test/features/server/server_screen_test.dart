import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lg;
import 'package:truenas_mobile/core/instances/instance_repository.dart';
import 'package:truenas_mobile/core/instances/instances_provider.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/quick_actions/quick_actions.dart';
import 'package:truenas_mobile/core/review/review_service.dart';
import 'package:truenas_mobile/core/security/biometric_auth.dart';
import 'package:truenas_mobile/core/settings/app_settings.dart';
import 'package:truenas_mobile/core/settings/settings_provider.dart';
import 'package:truenas_mobile/core/widgets/home_widgets.dart';
import 'package:truenas_mobile/features/lock/app_lock_gate.dart';
import 'package:truenas_mobile/features/server/server_screen.dart';
import 'package:truenas_mobile/shared/glass.dart';
import 'package:truenas_mobile/shared/theme.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';

import '../../support/biometric_fakes.dart';
import '../../support/fake_truenas_server.dart';
import '../../support/home_widget_fakes.dart';
import '../../support/memory_store.dart';
import '../../support/review_fakes.dart';

void main() {
  late FakeTrueNasServer server;
  late ProviderContainer container;

  setUp(() => HttpOverrides.global = null);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  Future<void> open(
    WidgetTester tester,
    Size size, {
    TargetPlatform platform = TargetPlatform.android,
    bool fromList = false,
    String? url,
    AppSettings settings = const AppSettings(),
    List<Override> overrides = const [],
    void Function(FakeTrueNasServer server)? before,
    bool openAlertsOnStart = false,
    QuickAction? quickAction,
    TransitionBuilder? builder,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      before?.call(server);
      final store = MemoryStore();
      await InstanceRepository(store).save([
        ServerInstance(
          id: '1',
          name: 'Home',
          url: url ?? 'http://127.0.0.1:${server.port}',
          authMethod: AuthMethod.password,
          username: 'truenas_admin',
          secret: 'secret',
        ),
      ]);
      container = ProviderContainer(
        overrides: [
          instanceRepositoryProvider.overrideWithValue(
            InstanceRepository(store),
          ),
          initialSettingsProvider.overrideWithValue(settings),
          ...overrides,
        ],
      );
      await container.read(instancesProvider.future);
    });
    // The screen connects from its first frame; build it with real timers
    // so the socket's ping timer isn't left in the fake test zone.
    await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light, platform: platform),
            builder: builder,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: fromList
                ? Builder(
                    builder: (context) => Scaffold(
                      body: Center(
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const ServerScreen('1'),
                            ),
                          ),
                          child: const Text('servers'),
                        ),
                      ),
                    ),
                  )
                : ServerScreen(
                    '1',
                    openAlertsOnStart: openAlertsOnStart,
                    quickAction: quickAction,
                  ),
          ),
        ),
      ),
    );
    if (fromList) {
      await tester.runAsync(() async {
        await tester.tap(find.text('servers'));
        await tester.pump();
      });
      // Let the page slide in.
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    // Disposing the screen closes its session, which needs real timers.
    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      container.dispose();
      await server.close();
    });
  }

  testWidgets('a tapped alert notification lands on the alerts list', (
    tester,
  ) async {
    await open(tester, const Size(400, 800), openAlertsOnStart: true);
    await tester.pumpAndSettle();
    expect(find.text('Alerts'), findsWidgets);
    expect(find.text('Pool tank state is DEGRADED'), findsOneWidget);
    await close(tester);
  });

  group('the rating request', () {
    late FakeReviewPrompter prompter;
    late MemoryStore history;
    late ReviewService review;

    // Enough use, long enough ago, that the next calm moment may ask.
    setUp(() async {
      prompter = FakeReviewPrompter();
      history = MemoryStore();
      var day = DateTime.now().subtract(const Duration(days: 30));
      review = ReviewService(
        store: history,
        prompter: prompter,
        appVersion: () async => '1.0.0',
        now: () => day,
      );
      for (var i = 0; i < ReviewService.minDaysUsed; i++) {
        await review.recordUse();
        day = day.add(const Duration(days: 2));
      }
      day = DateTime.now();
    });

    List<Override> overrides({Duration delay = const Duration(seconds: 1)}) => [
      reviewServiceProvider.overrideWithValue(review),
      reviewDelayProvider.overrideWithValue(delay),
    ];

    /// A server with nothing wrong and nothing running.
    void quiet(FakeTrueNasServer server) {
      server.alerts.clear();
      server.scrubRunning = false;
    }

    /// Lets the delay run out, in real time like the connection.
    Future<void> wait(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)),
      );
      await settle(tester);
    }

    testWidgets('comes after a quiet while on the dashboard', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        overrides: overrides(),
        before: quiet,
      );
      await wait(tester);
      expect(prompter.requests, 1);
      await close(tester);
    });

    testWidgets('waits for another time with a critical alert', (tester) async {
      await open(tester, const Size(400, 800), overrides: overrides());
      await wait(tester);
      expect(prompter.requests, 0);
      await close(tester);
    });

    testWidgets('waits for another time while a job runs', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        overrides: overrides(),
        before: (server) => server.alerts.clear(),
      );
      await wait(tester);
      expect(prompter.requests, 0);
      await close(tester);
    });

    testWidgets('does not interrupt another tab', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        overrides: overrides(delay: const Duration(seconds: 2)),
        before: quiet,
      );
      await tester.tap(find.text('Storage'));
      await tester.pump();
      await wait(tester);
      await wait(tester);
      expect(prompter.requests, 0);
      await close(tester);
    });

    testWidgets('does not come over a screen opened meanwhile', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        overrides: overrides(delay: const Duration(seconds: 2)),
        before: quiet,
      );
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await wait(tester);
      await wait(tester);
      expect(prompter.requests, 0);
      await close(tester);
    });

    testWidgets('is left out when the app was opened for a task', (
      tester,
    ) async {
      await open(
        tester,
        const Size(400, 800),
        overrides: overrides(),
        openAlertsOnStart: true,
        before: quiet,
      );
      await wait(tester);
      expect(prompter.requests, 0);
      await close(tester);
    });
  });

  group('a home screen shortcut', () {
    QuickAction shortcut(QuickActionKind kind, String target) =>
        QuickAction(serverId: '1', kind: kind, target: target);

    Iterable<String> calledMethods() => server.calls.map((c) => c.$1);

    testWidgets('starts an app without asking', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        quickAction: shortcut(QuickActionKind.appStart, 'jellyfin'),
      );
      await tester.pumpAndSettle();
      expect(calledMethods(), contains('app.start'));
      expect(find.text('jellyfin started'), findsOneWidget);
      await close(tester);
    });

    testWidgets('asks before it restarts an app', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        quickAction: shortcut(QuickActionKind.appRestart, 'jellyfin'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Restart jellyfin?'), findsOneWidget);
      expect(calledMethods(), isNot(contains('app.redeploy')));
      await tester.tap(find.widgetWithText(FilledButton, 'Restart'));
      await settle(tester);
      expect(calledMethods(), contains('app.redeploy'));
      await close(tester);
    });

    testWidgets('does nothing when the question is declined', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        quickAction: shortcut(QuickActionKind.appStop, 'jellyfin'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Stop jellyfin?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(calledMethods(), isNot(contains('app.stop')));
      await close(tester);
    });

    testWidgets('runs a cloud sync', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        quickAction: shortcut(QuickActionKind.cloudSyncRun, '1'),
      );
      await tester.pumpAndSettle();
      expect(calledMethods(), contains('cloudsync.sync'));
      expect(find.text('Started Photos to B2'), findsOneWidget);
      await close(tester);
    });

    for (final (kind, target, method, question, button) in [
      (
        QuickActionKind.appStart,
        'jellyfin',
        'app.start',
        'Start jellyfin?',
        'Start',
      ),
      (
        QuickActionKind.cloudSyncRun,
        '1',
        'cloudsync.sync',
        'Run Photos to B2 now?',
        'Run now',
      ),
    ]) {
      testWidgets('with the app lock, $method waits for unlock and a yes', (
        tester,
      ) async {
        final auth = FakeBiometricAuth(passes: false);
        await open(
          tester,
          const Size(400, 800),
          quickAction: shortcut(kind, target),
          settings: const AppSettings(appLock: true),
          overrides: [biometricAuthProvider.overrideWithValue(auth)],
          builder: (context, child) => AppLockGate(child: child!),
        );
        await tester.pumpAndSettle();
        expect(find.text('TrueNAS Mobile is locked'), findsOneWidget);
        expect(calledMethods(), isNot(contains(method)));

        auth.passes = true;
        await tester.tap(find.text('Unlock'));
        await tester.pumpAndSettle();
        expect(find.text(question), findsOneWidget);
        expect(calledMethods(), isNot(contains(method)));

        await tester.tap(find.widgetWithText(FilledButton, button));
        await settle(tester);
        expect(calledMethods(), contains(method));
        await close(tester);
      });
    }

    testWidgets('says so when its cloud sync task is gone', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        quickAction: shortcut(QuickActionKind.cloudSyncRun, '99'),
      );
      await tester.pumpAndSettle();
      expect(calledMethods(), isNot(contains('cloudsync.sync')));
      expect(find.text('That sync task no longer exists.'), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('the app settings are one tap away inside a server', (
    tester,
  ) async {
    await open(tester, const Size(400, 800));
    await tester.tap(find.byTooltip('App settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    await close(tester);
  });

  testWidgets('an open server keeps the home screen widgets current', (
    tester,
  ) async {
    final widgets = FakeHomeWidgets();
    await open(
      tester,
      const Size(400, 800),
      overrides: [homeWidgetsBridgeProvider.overrideWithValue(widgets)],
    );
    expect(widgets.servers['1']?['pools']['items'][0]['name'], 'tank');
    expect(widgets.servers['1']?['alerts']['count'], 1);
    await close(tester);
  });

  testWidgets('with widgets switched off nothing is saved for them', (
    tester,
  ) async {
    final widgets = FakeHomeWidgets();
    await open(
      tester,
      const Size(400, 800),
      settings: const AppSettings(homeWidgets: false),
      overrides: [homeWidgetsBridgeProvider.overrideWithValue(widgets)],
    );
    expect(widgets.document, isNull);
    await close(tester);
  });

  testWidgets('a running scrub floats over the server screen', (tester) async {
    await open(tester, const Size(400, 800));
    expect(find.text('Scrub · tank'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a list can be scrolled out from under the job card', (
    tester,
  ) async {
    await open(tester, const Size(400, 800));
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    final list = find.ancestor(
      of: find.text('API keys'),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(list).position;
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Shut down server')).dy,
      lessThan(tester.getTopLeft(find.text('Scrub · tank')).dy),
    );

    // Tapping the open tab again goes back to the top.
    expect(position.pixels, greaterThan(0));
    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    await close(tester);
  });

  testWidgets('phones get a bottom navigation bar', (tester) async {
    await open(tester, const Size(400, 800));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await close(tester);
  });

  testWidgets('the Apps tab shows how many apps have an update', (
    tester,
  ) async {
    await open(tester, const Size(400, 800));
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byType(Badge),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('with no update waiting the Apps tab has no badge', (
    tester,
  ) async {
    await open(
      tester,
      const Size(400, 800),
      before: (server) => server.apps.single['upgrade_available'] = false,
    );
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    await close(tester);
  });

  testWidgets('the glass tab bar carries the same badge', (tester) async {
    await open(tester, const Size(400, 800), platform: TargetPlatform.iOS);
    expect(find.byType(Badge), findsWidgets);
    expect(find.text('1'), findsWidgets);
    await close(tester);
  });

  testWidgets('tablets get a navigation rail', (tester) async {
    await open(tester, const Size(1024, 768));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('Storage'));
    await settle(tester);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      1,
    );
    await close(tester);
  });

  testWidgets('iPhones get a floating glass tab bar', (tester) async {
    await open(tester, const Size(400, 800), platform: TargetPlatform.iOS);
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // The bar draws each label twice: plain, and highlighted under the pill.
    await tester.tap(find.text('Storage').first);
    await settle(tester);
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      1,
    );
    await close(tester);
  });

  testWidgets('the glass tab bar is plain, but the selected tab is accent', (
    tester,
  ) async {
    await open(tester, const Size(400, 800), platform: TargetPlatform.iOS);
    final bar = tester.widget<lg.GlassTabBar>(find.byType(lg.GlassTabBar));
    final accent = Theme.of(tester.element(find.byType(lg.GlassTabBar)))
        .colorScheme
        .primary;
    // The glass is tinted with the page colour, so the bar is dark in the
    // dark theme and light in the light one, and nothing else is coloured.
    expect(
      bar.settings?.glassColor,
      AppPalette.of(tester.element(find.byType(lg.GlassTabBar))).background
          .withValues(alpha: 0.6),
    );
    expect(bar.indicatorColor, isNull);
    expect(bar.unselectedIconColor, isNull);
    expect(bar.unselectedLabelColor, isNull);
    // The selected one is the accent colour only, and not drawn larger or
    // heavier than the rest (that clipped a half-coloured "D").
    expect(bar.selectedIconColor, accent);
    expect(bar.selectedLabelColor, accent);
    expect(bar.magnification, 1);
    expect(
      bar.selectedLabelStyle?.fontWeight,
      bar.unselectedLabelStyle?.fontWeight,
    );
    await close(tester);
  });

  group('going back to the server list', () {
    testWidgets('asks before closing an open server', (tester) async {
      await open(tester, const Size(400, 800), fromList: true);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Disconnect from Home?'), findsOneWidget);

      // Staying keeps the server open.
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(find.text('Disconnect from Home?'), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Disconnect'));
        await tester.pump();
      });
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('servers'), findsOneWidget);
      await close(tester);
    });

    testWidgets('does not ask when the user turned that off', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        fromList: true,
        settings: const AppSettings(confirmLeave: false),
      );
      expect(find.byType(NavigationBar), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Disconnect from Home?'), findsNothing);
      expect(find.text('servers'), findsOneWidget);
      await close(tester);
    });

    testWidgets('asks on iOS too, with a glass dialog', (tester) async {
      await open(
        tester,
        const Size(400, 800),
        platform: TargetPlatform.iOS,
        fromList: true,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(GlassAlert), findsOneWidget);
      expect(find.text('Disconnect from Home?'), findsOneWidget);
      await close(tester);
    });

    testWidgets('does not ask when nothing is open yet', (tester) async {
      // Nothing listens here, so connecting fails and the error is shown.
      await open(
        tester,
        const Size(400, 800),
        fromList: true,
        url: 'http://127.0.0.1:1',
      );
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Disconnect from Home?'), findsNothing);
      expect(find.text('servers'), findsOneWidget);
      await close(tester);
    });
  });
}
