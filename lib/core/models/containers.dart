import 'json.dart';
import 'workloads.dart';

/// The device kinds a `container.*` container takes.
enum ContainerDeviceType {
  nic('NIC'),
  filesystem('FILESYSTEM'),
  gpu('GPU'),
  usb('USB');

  const ContainerDeviceType(this.value);

  /// The server's `attributes.dtype`.
  final String value;

  static ContainerDeviceType? parse(String dtype) {
    for (final type in values) {
      if (type.value == dtype) return type;
    }
    return null;
  }
}

/// One entry of a container's `devices`.
class ContainerDevice {
  const ContainerDevice({required this.id, required this.attributes});

  factory ContainerDevice.fromJson(Map<String, dynamic> json) =>
      ContainerDevice(
        id: asInt(json['id']),
        attributes: asMap(json['attributes']),
      );

  final int id;
  final Map<String, dynamic> attributes;

  String get dtype => (attributes['dtype'] ?? '').toString();

  ContainerDeviceType? get type => ContainerDeviceType.parse(dtype);

  /// What tells this device from another of its kind.
  String get detail {
    String text(String key) => (attributes[key] ?? '').toString();
    return switch (type) {
      ContainerDeviceType.nic => [
        text('nic_attach'),
        text('mac'),
      ].where((part) => part.isNotEmpty).join(' · '),
      ContainerDeviceType.filesystem => '${text('source')} → ${text('target')}',
      ContainerDeviceType.gpu => '${text('gpu_type')} · ${text('pci_address')}',
      ContainerDeviceType.usb =>
        text('device').isNotEmpty
            ? text('device')
            : [
                asMap(attributes['usb'])['vendor_id'],
                asMap(attributes['usb'])['product_id'],
              ].whereType<String>().join(':'),
      null => '',
    };
  }
}

/// A container with all its settings, from a `container.query` row.
class ContainerDetails {
  const ContainerDetails({
    required this.id,
    required this.state,
    required this.devices,
    required this.raw,
  });

  factory ContainerDetails.fromJson(Map<String, dynamic> json) =>
      ContainerDetails(
        id: asInt(json['id']),
        state: WorkloadState.parse(asMap(json['status'])['state']),
        devices: [
          for (final device in json['devices'] as List<dynamic>? ?? const [])
            ContainerDevice.fromJson(asMap(device)),
        ],
        raw: json,
      );

  final int id;
  final WorkloadState state;
  final List<ContainerDevice> devices;

  /// The row as the server sent it, which edits are compared against.
  final Map<String, dynamic> raw;

  String get name => (raw['name'] ?? '').toString();
  String get description => (raw['description'] ?? '').toString();

  /// Its root filesystem, whose first part is the pool.
  String get dataset => (raw['dataset'] ?? '').toString();
  bool get autostart => raw['autostart'] != false;

  /// MiB, or null for no limit.
  int? get memory => raw['memory'] is num ? asInt(raw['memory']) : null;

  /// The CPUs it may run on, such as `0-3`, or null for all.
  String? get cpuset => switch (raw['cpuset']) {
    final String s when s.isNotEmpty => s,
    _ => null,
  };

  /// `LOCAL` or `UTC`.
  String get time => (raw['time'] ?? 'LOCAL').toString();
  int get shutdownTimeout =>
      raw['shutdown_timeout'] is num ? asInt(raw['shutdown_timeout']) : 90;

  /// `DEFAULT`, `ISOLATED`, or null when container ids are host ids.
  String? get idmap => asMap(raw['idmap'])['type'] as String?;

  bool get isStopped => state == WorkloadState.stopped;
}

/// The settings the app edits, as `container.create` and `container.update`
/// take them.
class ContainerSettings {
  const ContainerSettings({
    required this.name,
    required this.description,
    required this.autostart,
    required this.memory,
    required this.cpuset,
    required this.time,
    required this.shutdownTimeout,
  });

  final String name;
  final String description;
  final bool autostart;
  final int? memory;
  final String? cpuset;
  final String time;
  final int shutdownTimeout;

  Map<String, dynamic> toPayload() => {
    'name': name,
    'description': description,
    'autostart': autostart,
    'memory': memory,
    'cpuset': cpuset,
    'time': time,
    'shutdown_timeout': shutdownTimeout,
  };

  /// Only what differs from [old], since `container.update` merges.
  Map<String, dynamic> changesFrom(ContainerDetails old) {
    final before = ContainerSettings(
      name: old.name,
      description: old.description,
      autostart: old.autostart,
      memory: old.memory,
      cpuset: old.cpuset,
      time: old.time,
      shutdownTimeout: old.shutdownTimeout,
    ).toPayload();
    return {
      for (final MapEntry(:key, :value) in toPayload().entries)
        if (before[key] != value) key: value,
    };
  }
}

/// An image of the registry, from `container.image.query_registry`. Names
/// look like `alpine:3.21:amd64:default` (distribution, release,
/// architecture, variant).
class ContainerImage {
  const ContainerImage({required this.name, required this.versions});

  factory ContainerImage.fromJson(Map<String, dynamic> json) => ContainerImage(
    name: (json['name'] ?? '').toString(),
    versions: [
      for (final v in json['versions'] as List<dynamic>? ?? const [])
        (asMap(v)['version'] ?? '').toString(),
    ]..sort((a, b) => b.compareTo(a)),
  );

  final String name;

  /// Newest first (they are build dates).
  final List<String> versions;

  String get title {
    final parts = name.split(':');
    return parts.length < 2 ? name : '${parts[0]} ${parts[1]}';
  }

  String? get architecture {
    final parts = name.split(':');
    return parts.length > 2 ? parts[2] : null;
  }

  /// `cloud` and the like; null for the plain image.
  String? get variant {
    final parts = name.split(':');
    return parts.length > 3 && parts[3] != 'default' ? parts[3] : null;
  }
}
