import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/core/session/truenas_session.dart';
import 'package:truenas_mobile/features/sharing/s3_screen.dart';
import 'package:truenas_mobile/features/sharing/shares_tab.dart';
import 'package:truenas_mobile/features/sharing/webshare_screen.dart';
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

  Future<void> connect(
    WidgetTester tester, {
    bool v27 = true,
    bool legacy = false,
  }) async {
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      server.v27 = v27;
      server.legacy = legacy;
      if (v27) {
        for (final (id, name) in [(9, 's3'), (10, 'webshare')]) {
          server.services.add({
            'id': id,
            'service': name,
            'enable': false,
            'state': 'STOPPED',
            'pids': [],
          });
        }
      }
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

  List<dynamic> paramsOf(String method) =>
      server.calls.lastWhere((c) => c.$1 == method).$2;

  Future<void> show(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(wrap(screen));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('the shares tab offers object storage and WebShare on 27', (
    tester,
  ) async {
    await connect(tester);
    await show(tester, Scaffold(body: SharesTab(session: session)));

    expect(find.text('Object Storage (S3)'), findsOneWidget);
    expect(find.text('1 bucket'), findsOneWidget);
    expect(find.text('WebShare'), findsOneWidget);
    await disconnect(tester);
  });

  for (final legacy in [false, true]) {
    testWidgets('a ${legacy ? '25.04' : '25.10'} server never sees it', (
      tester,
    ) async {
      await connect(tester, v27: false, legacy: legacy);
      await show(tester, Scaffold(body: SharesTab(session: session)));

      expect(find.text('SMB shares'), findsOneWidget);
      expect(find.text('Object Storage (S3)'), findsNothing);
      expect(find.text('WebShare'), findsNothing);
      expect(
        server.calls.where(
          (c) =>
              RegExp(r'^(s3\.|sharing\.s3|sharing\.webshare|truenas\.)')
                  .hasMatch(c.$1),
        ),
        isEmpty,
      );
      await disconnect(tester);
    });
  }

  testWidgets('a bucket is added, edited and deleted', (tester) async {
    await connect(tester);
    await show(tester, S3Screen(session: session));

    expect(find.text('backups'), findsOneWidget);
    expect(find.text('Owner: alice'), findsOneWidget);
    expect(
      find.text('Listens on every address, port 9000 (HTTP)'),
      findsOneWidget,
    );
    expect(find.textContaining('S3 service is stopped'), findsOneWidget);

    await tap(tester, find.byTooltip('Add bucket'));
    await tester.enterText(find.byKey(const Key('bucketName')), 'No');
    await tap(tester, find.text('Create'));
    expect(find.textContaining('3 to 63 lowercase'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('bucketName')), 'photos');
    await tester.pumpAndSettle();
    expect(find.text('New dataset: tank/photos'), findsOneWidget);
    await tap(tester, find.widgetWithText(AppSwitchTile, 'Versioning'));
    await tap(tester, find.text('Create'));
    expect(paramsOf('sharing.s3.create'), [
      {
        'name': 'photos',
        'owner': 'alice',
        'dataset': 'tank/photos',
        'versioning': 'ENABLED',
      },
    ]);

    await tap(tester, find.text('photos'));
    await tap(tester, find.widgetWithText(AppSwitchTile, 'Versioning'));
    await tap(tester, find.text('Save'));
    expect(paramsOf('sharing.s3.update'), [
      2,
      {'versioning': 'SUSPENDED'},
    ]);

    await tap(tester, find.text('photos'));
    await tap(tester, find.text('Delete'));
    expect(find.textContaining('stay on the pool'), findsOneWidget);
    await tap(tester, find.text('Delete').last);
    expect(server.s3Buckets.map((b) => b['name']), ['backups']);

    await tap(tester, find.byType(Switch));
    expect(server.s3Buckets.single['enabled'], isFalse);
    await disconnect(tester);
  });

  testWidgets('an existing dataset is served read-only', (tester) async {
    await connect(tester);
    await show(tester, S3Screen(session: session));

    await tap(tester, find.byTooltip('Add bucket'));
    await tester.enterText(find.byKey(const Key('bucketName')), 'films');
    await tap(tester, find.text('Serve an existing dataset'));
    // A read-only bucket has no versions.
    expect(find.text('Versioning'), findsNothing);
    await tap(tester, find.text('Create'));
    expect(paramsOf('sharing.s3.create'), [
      {
        'name': 'films',
        'owner': 'alice',
        'layout': 'DATASET',
        'dataset': 'tank',
      },
    ]);
    await disconnect(tester);
  });

  testWidgets('versioning without a licence says why', (tester) async {
    await connect(tester);
    server.unlicensed.add('S3_VERSIONING');
    await show(tester, S3Screen(session: session));

    await tap(tester, find.byTooltip('Add bucket'));
    expect(
      find.textContaining('Versioning needs a licence. This system'),
      findsOneWidget,
    );
    expect(find.text('Versioning'), findsNothing);
    await disconnect(tester);
  });

  testWidgets('an access key shows its secret once, can be disabled and '
      'deleted', (tester) async {
    await connect(tester);
    await show(tester, S3Screen(session: session));

    await tap(tester, find.byTooltip('Add access key'));
    await tester.enterText(find.byType(TextField), 'backup job');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Create'));
    expect(paramsOf('s3.accesskey.create'), [
      {'name': 'backup job', 'username': 'alice'},
    ]);
    expect(find.text('shown-only-once'), findsOneWidget);
    expect(find.byTooltip('Copy: Secret access key'), findsOneWidget);
    await tap(tester, find.text('Done'));
    expect(find.text('shown-only-once'), findsNothing);

    final menu = find.byWidgetPredicate((w) => w is PopupMenuButton);
    await tap(tester, menu.first);
    await tap(tester, find.text('Disable'));
    expect(paramsOf('s3.accesskey.update'), [
      1,
      {'enabled': false},
    ]);
    expect(find.text('Disabled'), findsOneWidget);

    await tap(tester, menu.first);
    await tap(tester, find.text('Delete'));
    await tap(tester, find.text('Delete').last);
    expect(server.s3Keys.map((k) => k['name']), ['backup job']);
    await disconnect(tester);
  });

  testWidgets('an expired access key cannot be switched on or off', (
    tester,
  ) async {
    await connect(tester);
    // The middleware refuses any update of a key whose expiry is past, and
    // calls a disabled one DISABLED rather than EXPIRED.
    server.s3Keys[0] = {
      ...server.s3Keys[0],
      'status': 'EXPIRED',
      'expires_at': {r'$date': 1700000000000},
    };
    server.s3Keys.add({
      ...server.s3Keys[0],
      'id': 2,
      'name': 'old',
      'enabled': false,
      'status': 'DISABLED',
    });
    await show(tester, S3Screen(session: session));

    final menu = find.byWidgetPredicate((w) => w is PopupMenuButton);
    for (final i in [0, 1]) {
      await tap(tester, menu.at(i));
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Disable'), findsNothing);
      expect(find.text('Enable'), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
    }
    await disconnect(tester);
  });

  testWidgets('a WebShare share is added, edited and deleted', (tester) async {
    await connect(tester);
    await show(tester, WebShareScreen(session: session));

    expect(find.text('files'), findsOneWidget);
    expect(find.textContaining('WebShare service is stopped'), findsOneWidget);

    await tap(tester, find.text('Add share'));
    await tap(tester, find.text('Create'));
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('shareName')), 'homes');
    await tap(tester, find.text('Home folders'));
    await tap(tester, find.text('Create'));
    expect(paramsOf('sharing.webshare.create'), [
      {'name': 'homes', 'path': '/mnt/tank', 'is_home_base': true},
    ]);

    await tap(tester, find.text('homes'));
    await tap(tester, find.widgetWithText(AppSwitchTile, 'Home folders'));
    await tap(tester, find.text('Save'));
    expect(paramsOf('sharing.webshare.update'), [
      2,
      {'is_home_base': false},
    ]);

    await tap(tester, find.text('homes'));
    await tap(tester, find.text('Delete'));
    await tap(tester, find.text('Delete').last);
    expect(server.webshares.map((s) => s['name']), ['files']);
    await disconnect(tester);
  });

  testWidgets('without a licence WebShare says why and only allows turning '
      'off', (tester) async {
    await connect(tester);
    server.unlicensed.add('WEBSHARE');
    await show(tester, WebShareScreen(session: session));

    expect(find.text('WebShare needs a licence'), findsOneWidget);
    expect(find.textContaining('not licensed'), findsOneWidget);
    expect(find.text('Add share'), findsNothing);
    await tap(tester, find.byType(Switch));
    expect(server.webshares.single['enabled'], isFalse);
    await disconnect(tester);
  });
}
