import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/session/truenas_session.dart';
import 'package:truenas_mobile/features/sharing/nfs_shares_screen.dart';
import 'package:truenas_mobile/features/sharing/nvmet_screen.dart';
import 'package:truenas_mobile/features/sharing/services_screen.dart';
import 'package:truenas_mobile/features/sharing/shares_tab.dart';
import 'package:truenas_mobile/features/sharing/smb_shares_screen.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';
import 'package:truenas_mobile/shared/ui.dart';

import '../../support/fake_truenas_server.dart';

void main() {
  late FakeTrueNasServer server;
  late TrueNasSession session;

  Widget wrap(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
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

  /// Taps [finder] and waits for the screen to catch up.
  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// The params of every call of [method].
  List<List<dynamic>> sent(String method) => [
    for (final (name, params) in server.calls)
      if (name == method) params,
  ];

  Future<void> disconnect(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await session.close();
      await server.close();
    });
  }

  testWidgets('shares tab summarises every protocol', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(Scaffold(body: SharesTab(session: session))));
    await settle(tester);

    expect(find.text('SMB shares'), findsOneWidget);
    expect(find.text('NFS shares'), findsOneWidget);
    expect(find.text('1 share'), findsNWidgets(2));
    expect(find.text('Targets: 1 · Extents: 1'), findsOneWidget);
    expect(find.text('Subsystems: 1'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('services can be started and set to start on boot', (
    tester,
  ) async {
    await connect(tester);
    await tester.pumpWidget(wrap(ServicesScreen(session: session)));
    await settle(tester);

    expect(find.text('NFS'), findsOneWidget);
    expect(find.text('Stopped'), findsOneWidget);
    await tester.tap(find.byWidgetPredicate((w) => w is PopupMenuButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start').last);
    await settle(tester);
    expect(server.services[1]['state'], 'RUNNING');
    expect(find.text('Stopped'), findsNothing);

    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(server.services[1]['enable'], isTrue);
    await disconnect(tester);
  });

  testWidgets('SMB shares can be added and switched off', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(SmbSharesScreen(session: session)));
    await settle(tester);

    expect(find.text('media'), findsOneWidget);
    expect(find.text('/mnt/tank/media'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(server.smbShares.single['enabled'], isFalse);

    await tester.tap(find.text('Add share'));
    await settle(tester);
    // The name defaults to the folder's last component.
    expect(find.widgetWithText(TextFormField, 'tank'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('shareName')), 'everything');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(server.smbShares.last['name'], 'everything');
    expect(server.smbShares.last['path'], '/mnt/tank');
    await disconnect(tester);
  });

  testWidgets('a new SMB share can be given a purpose', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(SmbSharesScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('Add share'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('sharePurpose')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Time Machine').last);
    await tester.pumpAndSettle();
    expect(find.text('Macs can back up to it.'), findsOneWidget);
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(server.smbShares.last['purpose'], 'TIMEMACHINE_SHARE');
    await disconnect(tester);
  });

  testWidgets('25.04 adds an SMB share without a purpose', (tester) async {
    await connect(tester, legacy: true);
    await tester.pumpWidget(wrap(SmbSharesScreen(session: session)));
    await settle(tester);
    await tester.tap(find.text('Add share'));
    await settle(tester);
    expect(find.byKey(const Key('sharePurpose')), findsNothing);
    await tester.tap(find.text('Create'));
    await settle(tester);
    final create = server.calls.lastWhere((c) => c.$1 == 'sharing.smb.create');
    expect((create.$2.single as Map).keys, ['name', 'path', 'comment']);
    await disconnect(tester);
  });

  for (final (legacy, key) in [(false, 'readonly'), (true, 'ro')]) {
    testWidgets('editing an SMB share sends `$key`', (tester) async {
      await connect(tester, legacy: legacy);
      await tester.pumpWidget(wrap(SmbSharesScreen(session: session)));
      await settle(tester);
      await tester.tap(find.text('media'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read only'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      final update = server.calls.lastWhere(
        (c) => c.$1 == 'sharing.smb.update',
      );
      expect(update.$2[1], {
        'comment': 'Movies',
        'enabled': true,
        key: true,
        'browsable': true,
      });
      await disconnect(tester);
    });
  }

  testWidgets('NFS share edit can make it writable or delete it', (
    tester,
  ) async {
    await connect(tester);
    await tester.pumpWidget(wrap(NfsSharesScreen(session: session)));
    await settle(tester);

    expect(find.text('Allowed: 192.168.1.0/24'), findsOneWidget);
    // The NFS service is stopped in the fake, so a banner offers to start it.
    expect(find.textContaining('NFS service is stopped'), findsOneWidget);

    await tester.tap(find.text('/mnt/tank/media'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppSwitchTile, 'Read only'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(server.nfsShares.single['ro'], isFalse);

    await tester.tap(find.text('/mnt/tank/media'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete share'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(server.nfsShares, isEmpty);
    expect(find.text('No shares yet'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('a zvol can be shared over NVMe-oF from nothing', (tester) async {
    await connect(tester);
    await tester.pumpWidget(wrap(NvmetScreen(session: session)));
    await settle(tester);
    expect(
      find.text('0 disks · No ports\nOnly allowed hosts can connect'),
      findsOneWidget,
    );

    await press(tester, find.text('Add subsystem'));
    await tester.enterText(find.byType(TextFormField), 'vmware');
    await press(tester, find.text('Create'));
    expect(sent('nvmet.subsys.create').single, [
      {'name': 'vmware'},
    ]);
    // Its own screen opens, saying what is still missing.
    expect(find.textContaining('Nothing is shared yet'), findsOneWidget);
    expect(find.textContaining('Add a port'), findsOneWidget);
    expect(find.textContaining('nothing can connect'), findsOneWidget);

    await press(tester, find.byTooltip('Add zvol or file'));
    expect(find.text('tank/vm (10 GiB)'), findsOneWidget);
    await press(tester, find.text('Create'));
    expect(sent('nvmet.namespace.create').single, [
      {'subsys_id': 2, 'device_type': 'ZVOL', 'device_path': 'zvol/tank/vm'},
    ]);
    expect(find.text('tank/vm'), findsOneWidget);

    await press(tester, find.byTooltip('Add port'));
    await press(tester, find.text('TCP · 192.168.1.10:4420'));
    expect(sent('nvmet.port_subsys.create').single, [
      {'port_id': 1, 'subsys_id': 2},
    ]);

    const nqn = 'nqn.2014-08.org.nvmexpress:uuid:laptop';
    await press(tester, find.byTooltip('Add host'));
    await tester.enterText(find.byType(TextFormField), nqn);
    await press(tester, find.text('Create'));
    expect(sent('nvmet.host.create').single, [
      {'hostnqn': nqn},
    ]);
    expect(sent('nvmet.host_subsys.create').single, [
      {'host_id': 1, 'subsys_id': 2},
    ]);
    expect(find.text(nqn), findsOneWidget);
    expect(find.textContaining('nothing can connect'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('NVMe-oF sharing can be paused and taken down', (tester) async {
    await connect(tester);
    server.nvmet['namespace']!.add({
      'id': 5,
      'subsys': {'id': 1},
      'device_type': 'FILE',
      'device_path': '/mnt/tank/media/disk.img',
      'enabled': true,
    });
    server.nvmet['port_subsys']!.add({
      'id': 6,
      'subsys': {'id': 1},
      'port': {'id': 1},
    });
    server.nvmet['host']!.add({'id': 7, 'hostnqn': 'nqn.2014-08.org.x:pc'});
    server.nvmet['host_subsys']!.add({
      'id': 8,
      'subsys': {'id': 1},
      'host': {'id': 7},
    });
    await tester.pumpWidget(
      wrap(NvmetSubsystemScreen(session: session, id: 1)),
    );
    await settle(tester);

    await press(tester, find.byType(Switch).first);
    expect(sent('nvmet.namespace.update').single, [
      5,
      {'enabled': false},
    ]);
    expect(find.text('Disabled'), findsOneWidget);

    // Each removal asks first: storage, port, host, in screen order.
    for (final method in [
      'nvmet.namespace.delete',
      'nvmet.port_subsys.delete',
    ]) {
      await press(tester, find.byTooltip('Remove').first);
      await press(tester, find.widgetWithText(FilledButton, 'Remove'));
      expect(sent(method), hasLength(1), reason: method);
    }
    await press(tester, find.byTooltip('Remove'));
    await press(tester, find.widgetWithText(FilledButton, 'Remove'));
    expect(sent('nvmet.host_subsys.delete').single, [8]);

    // Opening the disks to the whole network asks first.
    await press(tester, find.text('Allow any host'));
    await press(tester, find.widgetWithText(TextButton, 'Cancel'));
    expect(sent('nvmet.subsys.update'), isEmpty);
    await press(tester, find.text('Allow any host'));
    await press(tester, find.widgetWithText(FilledButton, 'Allow any host'));
    expect(sent('nvmet.subsys.update').single, [
      1,
      {'allow_any_host': true},
    ]);
    expect(find.byTooltip('Add host'), findsNothing);

    // Closing it again does not.
    await press(tester, find.text('Allow any host'));
    expect(sent('nvmet.subsys.update').last, [
      1,
      {'allow_any_host': false},
    ]);
    expect(find.byTooltip('Add host'), findsOneWidget);

    await press(tester, find.byWidgetPredicate((w) => w is PopupMenuButton));
    await press(tester, find.text('Delete subsystem'));
    await press(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(sent('nvmet.subsys.delete').single, [
      1,
      {'force': true},
    ]);
    await disconnect(tester);
  });

  testWidgets('a file and a typed port address can be shared', (tester) async {
    await connect(tester);
    // A server on DHCP lists no address, and has no port yet.
    server.nvmetAddresses = {};
    server.nvmet['port']!.clear();
    await tester.pumpWidget(
      wrap(NvmetSubsystemScreen(session: session, id: 1)),
    );
    await settle(tester);

    await press(tester, find.byTooltip('Add zvol or file'));
    await press(tester, find.text('File'));
    await tester.enterText(find.byKey(const Key('nvmetFileName')), 'disk.img');
    await tester.enterText(find.byType(TextFormField).last, '2');
    await press(tester, find.text('Create'));
    expect(sent('nvmet.namespace.create').single, [
      {
        'subsys_id': 1,
        'device_type': 'FILE',
        'device_path': '/mnt/tank/disk.img',
        'filesize': 2 * 1024 * 1024 * 1024,
      },
    ]);

    await press(tester, find.byTooltip('Add port'));
    await tester.enterText(find.byType(TextFormField).first, '10.0.0.5');
    await press(tester, find.text('Create'));
    expect(sent('nvmet.port.create').single, [
      {'addr_trtype': 'TCP', 'addr_traddr': '10.0.0.5', 'addr_trsvcid': 4420},
    ]);
    expect(find.text('TCP · 10.0.0.5:4420'), findsOneWidget);
    await disconnect(tester);
  });

  testWidgets('NVMe-oF shows a refusal and starts its stopped service', (
    tester,
  ) async {
    await connect(tester);
    server.services.add({
      'id': 9,
      'service': 'nvmet',
      'enable': false,
      'state': 'STOPPED',
      'pids': [],
    });
    server.nvmetRejection = '[EINVAL] No subsystem for you';
    await tester.pumpWidget(wrap(NvmetScreen(session: session)));
    await settle(tester);

    await press(tester, find.text('Add subsystem'));
    await tester.enterText(find.byType(TextFormField), 'x');
    await press(tester, find.text('Create'));
    expect(find.textContaining('No subsystem for you'), findsOneWidget);

    await press(tester, find.widgetWithText(TextButton, 'Start'));
    expect(server.services.last['state'], 'RUNNING');
    expect(find.textContaining('service is stopped'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('NVMe-oF is view only without the methods to change it', (
    tester,
  ) async {
    await connect(tester);
    server.nvmetReadOnly = true;
    await tester.pumpWidget(wrap(NvmetScreen(session: session)));
    await settle(tester);
    expect(find.textContaining('View only'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await press(tester, find.text('fast'));
    expect(find.byTooltip('Add zvol or file'), findsNothing);
    expect(find.byTooltip('Add port'), findsNothing);
    expect(find.byTooltip('Add host'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is PopupMenuButton), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    await disconnect(tester);
  });

  testWidgets('a 25.04 server shows nothing of NVMe-oF', (tester) async {
    await connect(tester);
    server.legacy = true;
    await tester.pumpWidget(wrap(Scaffold(body: SharesTab(session: session))));
    await settle(tester);

    expect(find.text('iSCSI'), findsOneWidget);
    expect(find.textContaining('NVMe'), findsNothing);
    expect(server.calls.where((c) => c.$1.startsWith('nvmet.')), isEmpty);
    await disconnect(tester);
  });
}
