// Renders the README screenshots against the fake server. Skipped in normal
// runs; regenerate with:
//   SCREENSHOTS=1 flutter test test/screenshots --update-goldens
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truenas_mobile/core/instances/instance_repository.dart';
import 'package:truenas_mobile/core/instances/instances_provider.dart';
import 'package:truenas_mobile/core/instances/server_instance.dart';
import 'package:truenas_mobile/features/instances/instances_screen.dart';
import 'package:truenas_mobile/l10n/generated/app_localizations.dart';
import 'package:truenas_mobile/shared/theme.dart';

import '../support/fake_truenas_server.dart';
import '../support/memory_store.dart';

final _skip = !Platform.environment.containsKey('SCREENSHOTS');

final _materialFonts =
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}'
    '/bin/cache/artifacts/material_fonts';

/// Roboto lacks arrows like →, which phones draw from a system font.
const _fallbackFont = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = File(file).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  late FakeTrueNasServer server;
  late ProviderContainer container;

  setUpAll(() async {
    if (_skip) return;
    // iOS themes ask for San Francisco by these names; Roboto stands in.
    for (final family in [
      'Roboto',
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
    ]) {
      await _loadFont(family, [
        for (final weight in ['Regular', 'Medium', 'Bold'])
          '$_materialFonts/Roboto-$weight.ttf',
      ]);
    }
    final pubCache =
        Platform.environment['PUB_CACHE'] ??
        '${Platform.environment['HOME']}/.pub-cache';
    final cupertinoIcons =
        '$pubCache/hosted/pub.dev/cupertino_icons-2.0.0/assets/CupertinoIcons.ttf';
    if (File(cupertinoIcons).existsSync()) {
      await _loadFont('packages/cupertino_icons/CupertinoIcons', [
        cupertinoIcons,
      ]);
    }
    await _loadFont('MaterialIcons', [
      '$_materialFonts/MaterialIcons-Regular.otf',
    ]);
    if (File(_fallbackFont).existsSync()) {
      await _loadFont('Fallback', [_fallbackFont]);
    }
  });

  setUp(() => HttpOverrides.global = _NasLan());

  Future<void> settle(WidgetTester tester, [int rounds = 10]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester,
    Brightness brightness, {
    TargetPlatform platform = TargetPlatform.android,
    bool play = false,
    _Device? device,
  }) async {
    debugDisableShadows = false;
    if (device != null) {
      tester.view.physicalSize = device.size;
      tester.view.padding = device.padding;
      tester.view.devicePixelRatio = device.pixelRatio;
    } else if (platform == TargetPlatform.iOS) {
      // An iPhone with a Dynamic Island and a home indicator.
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.padding = const FakeViewPadding(top: 177, bottom: 102);
      tester.view.devicePixelRatio = 3;
    } else if (play) {
      // Google Play wants 9:16; a 1080 x 1920 phone with a status bar gap.
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.padding = const FakeViewPadding(top: 66, bottom: 0);
      tester.view.devicePixelRatio = 2.75;
    } else {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
    }
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      server = await FakeTrueNasServer.start();
      _NasLan.port = server.port;
      _realisticSizes(server);
      final store = MemoryStore();
      await InstanceRepository(store).save([
        ServerInstance(
          id: '1',
          name: 'Home NAS',
          url: 'http://truenas.lan',
          authMethod: AuthMethod.password,
          username: 'truenas_admin',
          secret: 'secret',
          lastApiVersion: 'v25.10.5',
        ),
        const ServerInstance(
          id: '2',
          name: 'Backup box',
          url: 'https://backup.lan',
          authMethod: AuthMethod.apiKey,
          username: 'truenas_admin',
          secret: 'key',
          lastApiVersion: 'v25.04.2',
        ),
      ]);
      container = ProviderContainer(
        overrides: [
          instanceRepositoryProvider.overrideWithValue(
            InstanceRepository(store),
          ),
        ],
      );
      await container.read(instancesProvider.future);
    });
    await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildAppTheme(
              brightness,
              platform: platform,
              fontFamilyFallback: const ['Fallback'],
            ),
            home: const InstancesScreen(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      container.dispose();
      await server.close();
    });
    await tester.pump(const Duration(seconds: 16));
    debugDisableShadows = true;
  }

  Future<void> shot(
    WidgetTester tester,
    String name, {
    String dir = 'screenshots',
  }) async {
    await settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/$dir/$name.png'),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  // The server screen connects as it is built; build it with real timers so
  // the socket's ping timer isn't left in the fake test zone.
  Future<void> openServer(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.tap(find.text('Home NAS'));
      await tester.pump();
    });
    await settle(tester);
  }

  testWidgets('light', skip: _skip, (tester) async {
    await open(tester, Brightness.light);
    await shot(tester, 'servers');
    await openServer(tester);
    await shot(tester, 'dashboard');
    await tap(tester, 'Storage');
    await shot(tester, 'storage');
    await tap(tester, 'Apps');
    await shot(tester, 'apps');
    await close(tester);
  });

  // The test renderer has no Impeller, so the glass draws its frosted
  // fallback here; on a phone it refracts the content behind it.
  testWidgets('ios', skip: _skip, (tester) async {
    await open(tester, Brightness.light, platform: TargetPlatform.iOS);
    await openServer(tester);
    await shot(tester, 'dashboard_ios');
    await close(tester);
  });

  testWidgets('dark', skip: _skip, (tester) async {
    await open(tester, Brightness.dark);
    await openServer(tester);
    await tap(tester, 'More');
    await shot(tester, 'more');
    await tap(tester, 'Storage');
    await tap(tester, 'Data protection');
    await shot(tester, 'protection');
    await close(tester);
  });

  // Google Play phone screenshots: 1080 x 1920 (9:16), Android look, the same
  // made-up server as the README. Written to docs/play-store/screenshots.
  testWidgets('play store', skip: _skip, (tester) async {
    const dir = 'play-store/screenshots';
    await open(tester, Brightness.light, play: true);
    await shot(tester, '8-servers', dir: dir);
    await openServer(tester);
    await shot(tester, '1-dashboard', dir: dir);
    await tap(tester, 'Storage');
    await shot(tester, '2-storage', dir: dir);
    await tap(tester, 'Shares');
    await shot(tester, '4-shares', dir: dir);
    await tap(tester, 'Apps');
    await shot(tester, '3-apps', dir: dir);
    await close(tester);

    await open(tester, Brightness.dark, play: true);
    await openServer(tester);
    await shot(tester, '5-dashboard-dark', dir: dir);
    await tap(tester, 'More');
    await shot(tester, '7-more-dark', dir: dir);
    await tap(tester, 'Storage');
    await tap(tester, 'Data protection');
    await shot(tester, '6-data-protection-dark', dir: dir);
    await close(tester);
  });

  // App Store screenshots, iOS look: iPhone 6.3" (1206 x 2622), iPhone 6.9"
  // (1320 x 2868) and iPad 13" (2752 x 2064, landscape), the sizes App Store
  // Connect asks for. Written to docs/app-store/. The test renderer draws the
  // glass chrome as a frosted fallback, not the refraction a phone shows.
  for (final device in _appStoreDevices) {
    testWidgets('app store ${device.name}', skip: _skip, (tester) async {
      final dir = 'app-store/${device.name}';
      const ios = TargetPlatform.iOS;
      await open(tester, Brightness.light, platform: ios, device: device);
      await openServer(tester);
      await shot(tester, '1-dashboard', dir: dir);
      await tap(tester, 'Storage');
      await shot(tester, '2-storage', dir: dir);
      await tap(tester, 'Apps');
      await shot(tester, '3-apps', dir: dir);
      await tap(tester, 'Shares');
      await shot(tester, '4-shares', dir: dir);
      await close(tester);

      await open(tester, Brightness.dark, platform: ios, device: device);
      await openServer(tester);
      await shot(tester, '5-dashboard-dark', dir: dir);
      await tap(tester, 'More');
      await shot(tester, '6-more-dark', dir: dir);
      await tap(tester, 'Storage');
      await tap(tester, 'Data protection');
      await shot(tester, '7-data-protection-dark', dir: dir);
      await close(tester);
    });
  }

  // One picture of every screenshot for the README: phones and the GitHub
  // app ignore image widths, so separate images stack in a narrow column.
  testWidgets('overview', skip: _skip, (tester) async {
    await tester.runAsync(_composeOverview);
  });
}

/// Lays the screenshots out in two rows on one transparent image.
Future<void> _composeOverview() async {
  const rows = [
    ['servers', 'dashboard', 'dashboard_ios', 'storage'],
    ['apps', 'more', 'protection'],
  ];
  const tileWidth = 420.0;
  const tileHeight = tileWidth * 2340 / 1080;
  const gap = 32.0;
  const width = 4 * tileWidth + 3 * gap;
  const height = 2 * tileHeight + gap;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    var x = (width - (row.length * tileWidth + (row.length - 1) * gap)) / 2;
    final y = r * (tileHeight + gap);
    for (final name in row) {
      final bytes = await File('docs/screenshots/$name.png').readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final image = (await codec.getNextFrame()).image;
      final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, tileWidth, tileHeight),
        const Radius.circular(36),
      );
      canvas
        ..save()
        ..clipRRect(tile)
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          tile.outerRect,
          Paint()..filterQuality = FilterQuality.high,
        )
        ..restore()
        ..drawRRect(
          tile.deflate(1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0x33808080),
        );
      x += tileWidth + gap;
    }
  }
  final image = await recorder.endRecording().toImage(
    width.round(),
    height.round(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  await File('docs/screenshots/overview.png')
      .writeAsBytes(png!.buffer.asUint8List());
}

/// A screen size App Store Connect accepts for screenshots.
class _Device {
  const _Device(this.name, this.size, this.pixelRatio, this.padding);

  final String name;
  final Size size;
  final double pixelRatio;
  final FakeViewPadding padding;
}

const _appStoreDevices = [
  _Device(
    'iphone-6.3',
    Size(1206, 2622),
    3,
    FakeViewPadding(top: 186, bottom: 102),
  ),
  _Device(
    'iphone',
    Size(1320, 2868),
    3,
    FakeViewPadding(top: 186, bottom: 102),
  ),
  _Device('ipad', Size(2752, 2064), 2, FakeViewPadding(top: 48, bottom: 40)),
];

const _tib = 1 << 40;

/// Swaps the fixtures' byte-sized pool and datasets for terabytes.
void _realisticSizes(FakeTrueNasServer server) {
  server.pools = [
    {...samplePool, 'size': 16 * _tib, 'allocated': 9 * _tib, 'free': 7 * _tib},
  ];
  const used = {'tank': 9 * _tib, 'tank/media': 8 * _tib, 'tank/vm': _tib};
  for (final dataset in server.datasets) {
    final bytes = used[dataset['id']] ?? 0;
    dataset['used'] = {'parsed': bytes, 'value': '$bytes'};
    dataset['available'] = {'parsed': 7 * _tib, 'value': '${7 * _tib}'};
  }
}

/// Sends requests for truenas.lan to the fake server, so the screenshots
/// show a believable address.
class _NasLan extends HttpOverrides {
  static int port = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, proxyHost, proxyPort) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, port);
}
