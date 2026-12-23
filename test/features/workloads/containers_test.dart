import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/session/truenas_session.dart';
import 'package:truenas_mobile/features/workloads/apps_tab.dart';
import 'package:truenas_mobile/features/workloads/container_screen.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';

import '../../support/fake_truenas_server.dart';

void main() {
  late FakeTrueNasServer server;
  late TrueNasSession session;

  Widget wrap(Widget child) => ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  setUp(() => HttpOverrides.global = null);

  Future<void> start(
    WidgetTester tester, {
    void Function(FakeTrueNasServer)? setup,
  }) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      setup?.call(server);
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
    await tester.pumpWidget(wrap(AppsTab(session: session)));
    await settle(tester);
  }

  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await session.close();
      await server.close();
    });
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  List<dynamic> sent(String method) =>
      server.calls.firstWhere((c) => c.$1 == method).$2;

  Iterable<String> methods() => server.calls.map((c) => c.$1);

  Future<void> pickAlpine(WidgetTester tester) async {
    await tap(tester, find.byTooltip('New container'));
    await tap(tester, find.text('Image'));
    // Other architectures are left out.
    expect(find.text('ubuntu noble'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'alp');
    await tester.pump();
    expect(find.text('ubuntu noble'), findsNothing);
    await tap(tester, find.text('alpine 3.21'));
  }

  testWidgets('creates a container and gives it a network adapter', (
    tester,
  ) async {
    await start(tester);
    await pickAlpine(tester);
    await tester.enterText(field('Name'), 'web');
    await tester.enterText(field('Memory limit (MiB)'), '512');
    await tap(tester, find.text('Save'));

    expect(sent('container.create').single, {
      'name': 'web',
      'description': '',
      'autostart': true,
      'memory': 512,
      'cpuset': null,
      'time': 'LOCAL',
      'shutdown_timeout': 90,
      // The pool the server prefers, and the newest version.
      'pool': 'tank',
      'image': {
        'name': 'alpine:3.21:amd64:default',
        'version': '20261220_13:00',
      },
    });
    expect(sent('container.device.create').single, {
      'container': 4,
      'attributes': {'dtype': 'NIC', 'type': 'VIRTIO', 'nic_attach': null},
    });
    expect(find.text('Created web'), findsOneWidget);
    // Back on the list, which now has it.
    expect(find.text('web'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('shows the download, and adds no adapter when told not to', (
    tester,
  ) async {
    await start(tester, setup: (s) => s.holdContainerCreate = true);
    await pickAlpine(tester);
    await tester.enterText(field('Name'), 'web');
    await tap(tester, find.text('Add a network adapter'));
    await tap(tester, find.text('Save'));
    expect(find.text('Creating web'), findsOneWidget);
    expect(find.text('Downloading image: 12.0MB'), findsOneWidget);

    server.finishContainerCreate();
    await settle(tester);
    await settle(tester);
    expect(find.text('Created web'), findsOneWidget);
    expect(methods(), isNot(contains('container.device.create')));
    await stop(tester);
  });

  testWidgets('a refused image leaves the form filled in', (tester) async {
    await start(
      tester,
      setup: (s) => s.containerCreateError = '[EINVAL] Not licensed',
    );
    await tap(tester, find.byTooltip('New container'));
    await tap(tester, find.text('Save'));
    // Image and name.
    expect(find.text('Required'), findsNWidgets(2));
    expect(methods(), isNot(contains('container.create')));

    await tap(tester, find.text('Image'));
    await tap(tester, find.text('alpine 3.21'));
    await tester.enterText(field('Name'), 'web');
    await tap(tester, find.text('Save'));
    expect(find.textContaining('Not licensed'), findsOneWidget);
    expect(field('Name'), findsOneWidget);
    expect(find.text('web'), findsOneWidget);
    expect(methods(), isNot(contains('container.device.create')));
    await stop(tester);
  });

  testWidgets('edit sends only what changed, and no rename while running', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('debian'));
    expect(find.text('No limit'), findsOneWidget);
    expect(find.text('truenasbr0 · 00:a0:98:44:55:66'), findsOneWidget);

    await tap(tester, find.byTooltip('Edit'));
    expect(find.text('Stop the container to rename it.'), findsOneWidget);
    await tester.enterText(field('Memory limit (MiB)'), '2048');
    await tester.enterText(field('CPUs'), '0-1');
    await tap(tester, find.text('Save'));

    expect(sent('container.update'), [
      3,
      {'memory': 2048, 'cpuset': '0-1'},
    ]);
    expect(find.text('2.0 GiB'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('deleting a running one stops it and asks for snapshots too', (
    tester,
  ) async {
    await start(tester, setup: (s) => s.containerHasSnapshots = true);
    await tap(tester, find.text('debian'));
    await tap(tester, find.byTooltip('Delete'));
    expect(find.textContaining('is stopped first'), findsOneWidget);
    await tap(
      tester,
      find.text('Also delete its snapshots and child datasets'),
    );
    await tester.enterText(find.byType(TextField), 'debian');
    await tester.pump();
    await tap(tester, find.widgetWithText(FilledButton, 'Delete'));

    expect(sent('container.delete'), [
      3,
      {'force': true, 'recursive': true},
    ]);
    // Back on the list, without it.
    expect(find.byType(ContainerScreen), findsNothing);
    expect(find.text('No containers'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('adds a shared folder, a GPU and a USB device', (tester) async {
    await start(tester);
    await tap(tester, find.text('debian'));

    Future<void> add(String kind) async {
      await tap(tester, find.byTooltip('Add device'));
      await tap(tester, find.widgetWithText(ListTile, kind).last);
    }

    Map<String, dynamic> created() =>
        (server.calls.lastWhere((c) => c.$1 == 'container.device.create').$2[0]
                as Map<String, dynamic>)['attributes']
            as Map<String, dynamic>;

    await add('Shared folder');
    await tap(tester, find.text('Save'));
    expect(find.text('Must start with /mnt/'), findsOneWidget);
    await tester.enterText(field('Folder on the server'), '/mnt/tank/media');
    await tester.enterText(field('Path in the container'), '/media');
    await tap(tester, find.text('Save'));
    expect(created(), {
      'dtype': 'FILESYSTEM',
      'source': '/mnt/tank/media',
      'target': '/media',
    });
    expect(find.text('/mnt/tank/media → /media'), findsOneWidget);

    await add('GPU');
    await tap(tester, find.text('Save'));
    expect(created(), {
      'dtype': 'GPU',
      'pci_address': '0000:01:00.0',
      'gpu_type': 'NVIDIA',
    });

    await add('USB device');
    // A device in use is not offered.
    expect(find.text('In use'), findsNothing);
    await tap(tester, find.text('Save'));
    expect(created(), {'dtype': 'USB', 'device': 'usb_1_2', 'usb': null});
    await stop(tester);
  });

  testWidgets('changes an adapter, and removes it only once stopped', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('debian'));

    await tap(tester, find.text('Network adapter'));
    await tester.enterText(field('MAC address'), '00:a0:98:00:00:01');
    await tap(tester, find.text('Save'));
    final update = sent('container.device.update');
    expect(update[0], 20);
    expect((update[1] as Map)['attributes'], {
      'dtype': 'NIC',
      'type': 'VIRTIO',
      'nic_attach': 'truenasbr0',
      'mac': '00:a0:98:00:00:01',
      'trust_guest_rx_filters': false,
    });

    Future<void> remove() async {
      await tap(
        tester,
        find.descendant(
          of: find.widgetWithText(ListTile, 'Network adapter'),
          matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
        ),
      );
      await tap(tester, find.text('Remove').last);
    }

    await remove();
    expect(find.text('Stop the container to remove a device.'), findsOneWidget);
    expect(methods(), isNot(contains('container.device.delete')));

    await tap(tester, find.widgetWithText(OutlinedButton, 'Stop'));
    await tap(tester, find.widgetWithText(FilledButton, 'Stop'));
    await remove();
    await tap(tester, find.widgetWithText(FilledButton, 'Remove'));
    expect(sent('container.device.delete'), [20]);
    expect(find.textContaining('has no network'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('25.x keeps the plain list: nothing to open, make or ask', (
    tester,
  ) async {
    await start(tester, setup: (s) => s.legacy = true);
    expect(find.text('debian'), findsOneWidget);
    expect(find.byTooltip('New container'), findsNothing);
    await tap(tester, find.text('debian'));
    expect(find.byType(ContainerScreen), findsNothing);
    expect(
      methods().where(
        (m) => m.startsWith('container.') || m.startsWith('lxc.'),
      ),
      isEmpty,
    );
    await stop(tester);
  });

  testWidgets('a server that only lists containers offers no changes', (
    tester,
  ) async {
    await start(tester, setup: (s) => s.containerManagement = false);
    expect(find.byTooltip('New container'), findsNothing);
    await tap(tester, find.text('debian'));
    expect(find.byType(ContainerScreen), findsOneWidget);
    expect(find.byTooltip('Edit'), findsNothing);
    expect(find.byTooltip('Delete'), findsNothing);
    expect(find.byTooltip('Add device'), findsNothing);
    expect(find.text('Network adapter'), findsOneWidget);
    await stop(tester);
  });
}
