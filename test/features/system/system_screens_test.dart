import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/instance_repository.dart';
import 'package:truenas_mobile/core/instances/instances_provider.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/session/truenas_session.dart';
import 'package:truenas_mobile/features/server/more_tab.dart';
import 'package:truenas_mobile/features/system/api_keys_screen.dart';
import 'package:truenas_mobile/features/system/network_screen.dart';
import 'package:truenas_mobile/features/system/updates_screen.dart';
import 'package:truenas_mobile/features/system/users_screen.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';
import 'package:truenas_mobile/shared/theme.dart';

import '../../support/fake_truenas_server.dart';
import '../../support/memory_store.dart';

void main() {
  late FakeTrueNasServer server;
  late TrueNasSession session;

  Widget wrap(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  setUp(() => HttpOverrides.global = null);

  Future<void> connect(WidgetTester tester, {bool legacy = false}) async {
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      server.legacy = legacy;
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

  testWidgets('more tab lists accounts, system and activity', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: MoreTab(session: session, instanceId: '1', serverName: 'Home'),
        ),
      ),
    );
    await settle(tester);
    for (final label in [
      'Users',
      'API keys',
      'Network',
      'Certificates',
      'Updates',
      'Alerts',
    ]) {
      await tester.scrollUntilVisible(find.text(label), 100);
      expect(find.text(label), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.text('Shut down server'), 100);
    await tester.tap(find.text('Restart server'));
    await tester.pumpAndSettle();
    expect(find.text('Restart Home?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.calls.where((c) => c.$1 == 'system.reboot'), isEmpty);
    await disconnect(tester);
  });

  testWidgets('adds a user', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    expect(find.text('alice'), findsOneWidget);
    expect(find.text('root'), findsNothing);

    await tester.tap(find.text('Add user'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'Bad Name',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'pw',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Use lowercase'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'bob',
    );
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(server.users.map((u) => u['username']), contains('bob'));
    expect(find.text('bob'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('shows a one-time password for a user once', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'alice'),
        matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('One-time password'));
    await settle(tester);
    expect(find.text('One-time password for alice'), findsOneWidget);
    expect(find.text('1_abcdef-ghijkl-mnopqr-stuvwx'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    final call = server.calls.lastWhere(
      (c) => c.$1 == 'auth.generate_onetime_password',
    );
    expect(call.$2.single, {'username': 'alice'});
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('1_abcdef-ghijkl-mnopqr-stuvwx'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('no one-time password without the method', (tester) async {
    await connect(tester);
    server.oneTimePasswords = false;
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'alice'),
        matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('One-time password'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('edits a user and sends only what changed', (tester) async {
    // Tall enough to show the whole form without scrolling.
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);

    await tester.tap(find.text('alice'));
    await settle(tester);
    expect(find.text('Edit user'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Alice Jones',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'alice@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'New password'),
      'secret',
    );
    await tester.tap(find.text('Other groups'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'media'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('media'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);

    final update = server.calls.lastWhere((c) => c.$1 == 'user.update');
    expect(update.$2, [
      70,
      {
        'full_name': 'Alice Jones',
        'email': 'alice@example.com',
        'password': 'secret',
        'groups': [42],
      },
    ]);
    expect(find.textContaining('Alice Jones'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('the other groups list scrolls in an iOS dialog', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await connect(tester);
    for (var i = 0; i < 30; i++) {
      server.groups.add({
        'id': 500 + i,
        'name': 'extra$i',
        'builtin': false,
        'users': <int>[],
      });
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light, platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: UsersScreen(session: session),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('alice'));
    await settle(tester);
    await tester.tap(find.text('Other groups'));
    await tester.pumpAndSettle();

    // Squeeze the window so the list is taller than the dialog.
    tester.view.physicalSize = const Size(800, 700);
    await tester.pumpAndSettle();
    // Off the bottom of the window until the dialog is scrolled.
    expect(tester.getTopLeft(find.text('extra29')).dy, greaterThan(700));
    await tester.drag(
      find.byType(CheckboxListTile).first,
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('extra29')).dy, lessThan(700));
    await disconnect(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a user cannot lose the full name', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('alice'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      ' ',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Required'), findsOneWidget);
    expect(server.calls.where((c) => c.$1 == 'user.update'), isEmpty);
    await disconnect(tester);
  });

  testWidgets('a user with no changes saves nothing', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('alice'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(server.calls.where((c) => c.$1 == 'user.update'), isEmpty);
    expect(find.text('Edit user'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('a system account only offers what the server allows', (
    tester,
  ) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('Show system accounts'));
    await settle(tester);
    await tester.tap(find.text('root'));
    await settle(tester);
    expect(find.text('Edit user'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Username'), findsNothing);
    expect(find.text('Other groups'), findsNothing);
    expect(find.text('Locked'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'New password'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('edits a group name and members', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(UsersScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('media'));
    await settle(tester);
    expect(find.text('Edit group'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Group name'),
      'videos',
    );
    await tester.tap(find.widgetWithText(CheckboxListTile, 'alice'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);

    final update = server.calls.lastWhere((c) => c.$1 == 'group.update');
    expect(update.$2, [
      42,
      {
        'name': 'videos',
        'users': [70],
      },
    ]);
    expect(find.text('videos'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('shows a new API key once with a copy button', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(ApiKeysScreen(session: session)));
    await settle(tester);
    expect(find.text('home-assistant'), findsOneWidget);

    await tester.tap(find.text('Add API key'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Key name'), 'ci');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('Copy your API key'), findsOneWidget);
    expect(find.text('2-SECRETKEY'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('ci'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('network shows gateway, DNS and interfaces', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(NetworkScreen(session: session)));
    await settle(tester);
    expect(find.text('192.168.1.1'), findsOneWidget);
    expect(find.text('1.1.1.1\n9.9.9.9'), findsOneWidget);
    expect(find.text('enp1s0 · Onboard'), findsOneWidget);
    expect(find.text('Link up'), findsOneWidget);
    expect(find.text('Link down'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('certificates flag expired ones', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(CertificatesScreen(session: session)));
    await settle(tester);
    expect(find.text('truenas_default'), findsOneWidget);
    expect(find.text('Valid until Oct 13, 2026'), findsOneWidget);
    expect(find.text('Expired'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('shows the update profile and changes it', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(UpdatesScreen(session: session, instanceId: '1')),
    );
    await settle(tester);
    await tester.tap(find.text('Update profile: General'));
    await tester.pumpAndSettle();
    // Developer is not available to this server, so it is not offered.
    expect(find.text('Developer'), findsNothing);
    await tester.tap(find.text('Early Adopter'));
    await settle(tester);
    final update = server.calls.lastWhere((c) => c.$1 == 'update.update');
    expect(update.$2.single, {'profile': 'EARLY_ADOPTER'});
    expect(find.text('Update profile: Early Adopter'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('25.04 shows no update profile', (tester) async {
    await connect(tester, legacy: true);
    await tester.pumpWidget(
      wrap(UpdatesScreen(session: session, instanceId: '1')),
    );
    await settle(tester);
    expect(find.text('25.10.8 is available'), findsOneWidget);
    expect(find.textContaining('Update profile'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('installs an update after confirming', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(UpdatesScreen(session: session, instanceId: '1')),
    );
    await settle(tester);
    expect(find.text('Running 25.10.7'), findsOneWidget);
    expect(find.text('25.10.8 is available'), findsOneWidget);
    expect(find.text('Running now'), findsOneWidget);

    await tester.tap(find.text('Install and restart'));
    await tester.pumpAndSettle();
    expect(find.text('Install 25.10.8?'), findsOneWidget);
    await tester.tap(find.text('Install and restart').last);
    await settle(tester);
    expect(server.calls.map((c) => c.$1), contains('update.run'));
    await disconnect(tester);
  });

  testWidgets('installs an update without restarting', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(UpdatesScreen(session: session, instanceId: '1')),
    );
    await settle(tester);
    expect(find.text('Download size: 1.0 GiB'), findsOneWidget);

    await tester.tap(find.text('Install, restart later'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install, restart later').last);
    await settle(tester);
    final run = server.calls.lastWhere((c) => c.$1 == 'update.run');
    expect(run.$2.single, {'reboot': false});
    await disconnect(tester);
  });

  testWidgets('offers a restart once an update is installed', (tester) async {
    await connect(tester);
    server.rebootRequired = true;
    final store = MemoryStore();
    await InstanceRepository(store).save([
      ServerInstance(
        id: '1',
        name: 'Home',
        url: 'http://127.0.0.1:${server.port}',
        authMethod: AuthMethod.password,
        username: 'truenas_admin',
        secret: 'secret',
      ),
    ]);
    final container = ProviderContainer(
      overrides: [
        instanceRepositoryProvider.overrideWithValue(InstanceRepository(store)),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(instancesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: wrap(
          UpdatesScreen(session: session, instanceId: '1', serverName: 'Home'),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('An update is installed. Restart to finish.'), findsOne);
    expect(find.text('Install and restart'), findsNothing);

    await tester.tap(find.text('Restart now'));
    await tester.pumpAndSettle();
    expect(find.text('Restart Home?'), findsOneWidget);
    await tester.tap(find.text('Restart').last);
    // No settling: the screen that opens waits with a spinner.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(server.calls.map((c) => c.$1), contains('system.reboot'));
    // The server reopens and waits for the restart instead of dropping the
    // user on the server list.
    expect(find.text('Waiting for Home to shut down…'), findsOneWidget);
    expect(find.byType(UpdatesScreen), findsNothing);
    await disconnect(tester);
  });

  testWidgets('activates an older boot environment', (tester) async {
    await connect(tester);
    await tester.pumpWidget(
      wrap(UpdatesScreen(session: session, instanceId: '1')),
    );
    await settle(tester);

    final menu = find.descendant(
      of: find.widgetWithText(ListTile, '25.10.6'),
      matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
    );
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use on next boot'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Boot 25.10.6 next time?'), findsOneWidget);
    await tester.tap(find.text('Use on next boot'));
    await settle(tester);
    expect(
      server.bootEnvironments.firstWhere(
        (e) => e['id'] == '25.10.6',
      )['activated'],
      isTrue,
    );
    expect(find.text('Used on next boot'), findsOneWidget);
    await disconnect(tester);
  });
}
