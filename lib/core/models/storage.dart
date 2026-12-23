import 'json.dart';

/// A vdev or disk in a pool's topology.
class Vdev {
  const Vdev({
    required this.name,
    required this.type,
    required this.status,
    required this.readErrors,
    required this.writeErrors,
    required this.checksumErrors,
    required this.children,
    this.disk,
  });

  factory Vdev.fromJson(Map<String, dynamic> json) {
    final stats = asMap(json['stats']);
    return Vdev(
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      readErrors: asInt(stats['read_errors']),
      writeErrors: asInt(stats['write_errors']),
      checksumErrors: asInt(stats['checksum_errors']),
      disk: json['disk'] as String?,
      children: [
        for (final child in (json['children'] as List<dynamic>? ?? const []))
          Vdev.fromJson(asMap(child)),
      ],
    );
  }

  final String name;

  /// `MIRROR`, `RAIDZ1`, `RAIDZ2`, `RAIDZ3`, `DRAID…`, `STRIPE` or `DISK`.
  final String type;
  final String status;
  final int readErrors;
  final int writeErrors;
  final int checksumErrors;

  /// The disk name (e.g. `sda`) for leaf vdevs.
  final String? disk;
  final List<Vdev> children;

  int get errors => readErrors + writeErrors + checksumErrors;
  bool get online => status == 'ONLINE';
}

/// The last or current scrub/resilver of a pool.
class PoolScan {
  const PoolScan({
    required this.function,
    required this.state,
    required this.percentage,
    required this.errors,
    required this.paused,
    this.endTime,
  });

  factory PoolScan.fromJson(Map<String, dynamic> json) => PoolScan(
    function: (json['function'] ?? '').toString(),
    state: (json['state'] ?? '').toString(),
    percentage: asDouble(json['percentage']),
    errors: asInt(json['errors']),
    paused: json['pause'] != null,
    endTime: asDate(json['end_time']),
  );

  /// `SCRUB` or `RESILVER`.
  final String function;

  /// `SCANNING`, `FINISHED` or `CANCELED`.
  final String state;
  final double percentage;
  final int errors;
  final bool paused;
  final DateTime? endTime;

  bool get running => state == 'SCANNING';
}

/// A pool from `pool.query`, including its topology.
class PoolDetail {
  const PoolDetail({
    required this.id,
    required this.name,
    required this.status,
    required this.healthy,
    required this.size,
    required this.allocated,
    required this.free,
    required this.topology,
    this.scan,
    this.statusDetail,
  });

  factory PoolDetail.fromJson(Map<String, dynamic> json) {
    final topology = asMap(json['topology']);
    final scan = json['scan'];
    return PoolDetail(
      id: asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      healthy: json['healthy'] == true,
      size: asInt(json['size']),
      allocated: asInt(json['allocated']),
      free: asInt(json['free']),
      statusDetail: json['status_detail'] as String?,
      scan: scan is Map<String, dynamic> ? PoolScan.fromJson(scan) : null,
      topology: {
        for (final group in const [
          'data',
          'log',
          'cache',
          'spare',
          'special',
          'dedup',
        ])
          if ((topology[group] as List<dynamic>? ?? const []).isNotEmpty)
            group: [
              for (final vdev in topology[group] as List<dynamic>)
                Vdev.fromJson(asMap(vdev)),
            ],
      },
    );
  }

  final int id;
  final String name;
  final String status;
  final bool healthy;
  final int size;
  final int allocated;
  final int free;
  final String? statusDetail;
  final PoolScan? scan;

  /// Vdev groups that are present: `data`, `log`, `cache`, `spare`,
  /// `special`, `dedup`.
  final Map<String, List<Vdev>> topology;

  double get usedFraction => size == 0 ? 0 : allocated / size;
}

/// A dataset or zvol from `pool.dataset.query`.
class Dataset {
  const Dataset({
    required this.id,
    required this.pool,
    required this.isVolume,
    required this.used,
    required this.available,
    required this.encrypted,
    required this.locked,
    this.mountpoint,
    this.compression,
    this.compressRatio,
    this.volsize,
  });

  factory Dataset.fromJson(Map<String, dynamic> json) {
    Object? parsed(String key) => asMap(json[key])['parsed'];
    String? value(String key) => asMap(json[key])['value']?.toString();
    final volsize = parsed('volsize');
    return Dataset(
      id: (json['id'] ?? json['name'] ?? '').toString(),
      pool: (json['pool'] ?? '').toString(),
      isVolume: json['type'] == 'VOLUME',
      used: asInt(parsed('used')),
      available: asInt(parsed('available')),
      encrypted: json['encrypted'] == true,
      locked: json['locked'] == true,
      mountpoint: json['mountpoint'] as String?,
      compression: value('compression'),
      compressRatio: value('compressratio'),
      volsize: volsize is num ? volsize.toInt() : null,
    );
  }

  /// Full name, e.g. `tank/media/photos`.
  final String id;
  final String pool;
  final bool isVolume;
  final int used;
  final int available;
  final bool encrypted;
  final bool locked;
  final String? mountpoint;
  final String? compression;
  final String? compressRatio;
  final int? volsize;

  String get shortName => id.split('/').last;

  /// 0 for the pool's root dataset.
  int get depth => '/'.allMatches(id).length;

  bool get isRoot => !id.contains('/');
}

/// A ZFS snapshot.
class Snapshot {
  const Snapshot({
    required this.id,
    required this.dataset,
    required this.name,
    required this.used,
    required this.referenced,
    this.created,
  });

  factory Snapshot.fromJson(Map<String, dynamic> json) {
    final properties = asMap(json['properties']);
    Object? parsed(String key) => asMap(properties[key])['parsed'];
    final id = (json['id'] ?? json['name'] ?? '').toString();
    // `{$date: ms}` up to 25.10, seconds since the epoch on 27.
    final creation = parsed('creation');
    return Snapshot(
      id: id,
      dataset: (json['dataset'] ?? id.split('@').first).toString(),
      name: (json['snapshot_name'] ?? id.split('@').last).toString(),
      used: asInt(parsed('used')),
      referenced: asInt(parsed('referenced')),
      created: asDate(creation is num ? creation * 1000 : creation),
    );
  }

  /// `dataset@name`.
  final String id;
  final String dataset;
  final String name;
  final int used;
  final int referenced;
  final DateTime? created;
}

/// A physical disk from `disk.query`.
class Disk {
  const Disk({
    required this.name,
    required this.size,
    required this.isSsd,
    this.identifier,
    this.serial,
    this.model,
    this.pool,
    this.rotationRate,
    this.smartEnabled = true,
    this.temperature,
  });

  factory Disk.fromJson(Map<String, dynamic> json) => Disk(
    name: (json['name'] ?? json['devname'] ?? '').toString(),
    size: asInt(json['size']),
    isSsd: json['type'] == 'SSD',
    identifier: json['identifier'] as String?,
    serial: json['serial'] as String?,
    model: json['model'] as String?,
    pool: json['pool'] as String?,
    rotationRate: json['rotationrate'] is num
        ? (json['rotationrate'] as num).toInt()
        : null,
    smartEnabled: json['togglesmart'] != false,
  );

  final String name;
  final int size;
  final bool isSsd;

  /// What `smart.test.manual_test` calls the disk.
  final String? identifier;
  final String? serial;
  final String? model;

  /// Pool the disk belongs to, or null when unused.
  final String? pool;
  final int? rotationRate;

  /// Whether S.M.A.R.T. monitoring is switched on for the disk.
  final bool smartEnabled;

  /// Degrees Celsius, when the server reports it.
  final double? temperature;

  Disk withTemperature(double? value) => Disk(
    name: name,
    size: size,
    isSsd: isSsd,
    identifier: identifier,
    serial: serial,
    model: model,
    pool: pool,
    rotationRate: rotationRate,
    smartEnabled: smartEnabled,
    temperature: value,
  );
}

/// The kinds of S.M.A.R.T. self-test (`smart.test.manual_test` `type`).
enum SmartTestType {
  short('SHORT'),
  long('LONG'),
  conveyance('CONVEYANCE'),
  offline('OFFLINE');

  const SmartTestType(this.apiName);

  final String apiName;
}

/// One entry of a disk's self-test log (`smart.test.results`).
class SmartTest {
  const SmartTest({
    required this.number,
    required this.description,
    required this.status,
    this.statusVerbose,
    this.remaining,
    this.lifetime,
    this.lbaOfFirstError,
  });

  factory SmartTest.fromJson(Map<String, dynamic> json) => SmartTest(
    number: asInt(json['num']),
    description: (json['description'] ?? '').toString(),
    status: (json['status'] ?? '').toString(),
    statusVerbose: json['status_verbose'] as String?,
    remaining: json['remaining'] is num
        ? (json['remaining'] as num).toDouble()
        : null,
    lifetime: json['lifetime'] is num
        ? (json['lifetime'] as num).toInt()
        : null,
    lbaOfFirstError: json['lba_of_first_error'] is num
        ? (json['lba_of_first_error'] as num).toInt()
        : null,
  );

  final int number;

  /// For example "Short offline".
  final String description;

  /// `SUCCESS`, `RUNNING`, `ABORTED` or a failure such as `FAILED`.
  final String status;
  final String? statusVerbose;

  /// Percent still to do while the test runs.
  final double? remaining;

  /// Power-on hours when the test ran.
  final int? lifetime;
  final int? lbaOfFirstError;

  bool get passed => status == 'SUCCESS';
  bool get running => status == 'RUNNING';
  bool get aborted => status == 'ABORTED';
  bool get failed => !passed && !running && !aborted;
}

/// A disk's self-test log, newest test first, and the test running now.
class SmartResults {
  const SmartResults({required this.tests, this.progress});

  factory SmartResults.fromJson(Map<String, dynamic> json) {
    final current = json['current_test'];
    return SmartResults(
      tests: [
        for (final test in (json['tests'] as List<dynamic>? ?? const []))
          SmartTest.fromJson(asMap(test)),
      ]..sort((a, b) => a.number.compareTo(b.number)),
      progress: current is Map && current['progress'] is num
          ? (current['progress'] as num).toDouble()
          : null,
    );
  }

  static const none = SmartResults(tests: []);

  final List<SmartTest> tests;

  /// Percent done of the running test, null when none runs.
  final double? progress;

  bool get running => progress != null || tests.any((t) => t.running);

  /// The newest test that found a problem, whether or not later ones passed.
  SmartTest? get lastFailed {
    for (final test in tests) {
      if (test.failed) return test;
    }
    return null;
  }

  /// The newest test that has finished, running ones skipped.
  SmartTest? get lastFinished {
    for (final test in tests) {
      if (!test.running) return test;
    }
    return null;
  }
}

/// One row of a disk's S.M.A.R.T. attribute table (`disk.smart_attributes`).
class SmartAttribute {
  const SmartAttribute({
    required this.id,
    required this.name,
    this.value,
    this.worst,
    this.threshold,
    this.whenFailed = '',
    this.raw = 0,
  });

  /// Reads one attribute the way smartctl prints it: `raw` is either
  /// `{value, string}` or a bare number or string.
  factory SmartAttribute.fromJson(Map<String, dynamic> json) {
    final raw = json['raw'] ?? json['raw_value'];
    final text = raw is Map ? raw['string'] : raw;
    final number = raw is Map ? raw['value'] : raw;
    return SmartAttribute(
      id: asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      value: json['value'] is num ? (json['value'] as num).toInt() : null,
      worst: json['worst'] is num ? (json['worst'] as num).toInt() : null,
      threshold: (json['thresh'] ?? json['threshold']) is num
          ? ((json['thresh'] ?? json['threshold']) as num).toInt()
          : null,
      whenFailed: (json['when_failed'] ?? '').toString(),
      raw: _leadingInt(text) ?? (number is num ? number.toInt() : 0),
    );
  }

  /// First whole number in [text]: drives write raw values like
  /// `12345h+12m+3.000s` or `0 (0 0 0)`, and the number alone is what counts.
  static int? _leadingInt(Object? text) {
    if (text is num) return text.toInt();
    if (text is! String) return null;
    final match = RegExp(r'\d+').firstMatch(text);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  final int id;
  final String name;

  /// Normalised value, 100 or 253 when new, falling towards [threshold].
  final int? value;
  final int? worst;
  final int? threshold;

  /// Empty, `-`, `In_the_past` or `FAILING_NOW`.
  final String whenFailed;

  /// The raw count: sectors, hours, ...
  final int raw;

  bool get failingNow => whenFailed.toUpperCase().contains('NOW');
  bool get failedBefore =>
      !failingNow &&
      whenFailed.isNotEmpty &&
      whenFailed != '-' &&
      whenFailed.toUpperCase().contains('PAST');
}

/// How a disk looks overall.
enum SmartHealth { good, warning, critical }

/// The attribute table of a disk, with the few values that say how it is.
class SmartAttributes {
  const SmartAttributes(this.attributes);

  /// Accepts the bare list, or a map holding it under `attributes`/`table`.
  factory SmartAttributes.fromJson(Object? json) {
    final rows = json is Map ? (json['attributes'] ?? json['table']) : json;
    return SmartAttributes([
      if (rows is List)
        for (final row in rows)
          if (row is Map) SmartAttribute.fromJson(asMap(row)),
    ]);
  }

  static const none = SmartAttributes([]);

  final List<SmartAttribute> attributes;

  bool get isEmpty => attributes.isEmpty;

  SmartAttribute? _byId(int id) {
    for (final attribute in attributes) {
      if (attribute.id == id) return attribute;
    }
    return null;
  }

  /// Hours the disk has run (attribute 9), when it says.
  int? get powerOnHours => _byId(9)?.raw;

  /// Sectors the disk has moved to spares (attribute 5).
  int? get reallocatedSectors => _byId(5)?.raw;

  /// Sectors waiting to be moved (attribute 197).
  int? get pendingSectors => _byId(197)?.raw;

  /// Sectors that could not be read or moved (attribute 198).
  int? get uncorrectableSectors => _byId(198)?.raw;

  /// Attributes the disk itself says are past their limit.
  bool get anyFailingNow => attributes.any((a) => a.failingNow);
  bool get anyFailedBefore => attributes.any((a) => a.failedBefore);

  /// Whether sectors are going bad: any of the three sector counters is up.
  bool get sectorsBad =>
      (reallocatedSectors ?? 0) > 0 ||
      (pendingSectors ?? 0) > 0 ||
      (uncorrectableSectors ?? 0) > 0;
}

/// Overall health from the self-test log and the attribute table, either of
/// which may be missing. Null when neither says anything.
///
/// Critical: an attribute is failing now, or the newest finished self-test
/// failed. Warning: sectors are going bad, an attribute failed in the past, or
/// an older self-test failed.
SmartHealth? smartHealth(SmartResults? results, SmartAttributes? attributes) {
  final hasTests = results != null && results.tests.isNotEmpty;
  final hasAttributes = attributes != null && !attributes.isEmpty;
  if (!hasTests && !hasAttributes) return null;
  if ((hasAttributes && attributes.anyFailingNow) ||
      (hasTests && results.lastFinished?.failed == true)) {
    return SmartHealth.critical;
  }
  if ((hasAttributes &&
          (attributes.sectorsBad || attributes.anyFailedBefore)) ||
      (hasTests && results.lastFailed != null)) {
    return SmartHealth.warning;
  }
  return SmartHealth.good;
}
