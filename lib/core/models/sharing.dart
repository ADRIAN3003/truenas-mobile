import 'json.dart';

/// A system service from `service.query`.
class ServiceEntry {
  const ServiceEntry({
    required this.id,
    required this.service,
    required this.enable,
    required this.state,
  });

  factory ServiceEntry.fromJson(Map<String, dynamic> json) => ServiceEntry(
    id: asInt(json['id']),
    service: (json['service'] ?? '').toString(),
    enable: json['enable'] == true,
    state: (json['state'] ?? 'UNKNOWN').toString(),
  );

  final int id;

  /// Internal name, e.g. `cifs`, `nfs`, `ssh`.
  final String service;

  /// Starts on boot.
  final bool enable;

  /// `RUNNING`, `STOPPED`, `CRASHED`, …
  final String state;

  bool get running => state == 'RUNNING';

  /// A readable name; these are protocol names, so they are not translated.
  String get displayName => switch (service) {
    'cifs' => 'SMB',
    'iscsitarget' => 'iSCSI',
    'nvmet' => 'NVMe-oF',
    'smartd' => 'S.M.A.R.T.',
    'webshare' => 'WebShare',
    'truesearch' => 'TrueSearch',
    'netdata' => 'Netdata',
    'truecommand' => 'TrueCommand',
    _ => service.toUpperCase(),
  };
}

/// The purposes (25.10 and newer) the app can create a share with, the
/// server's default first. `EXTERNAL_SHARE` needs a remote path and
/// `LEGACY_SHARE` is only for migrated shares.
const smbSharePurposes = [
  'DEFAULT_SHARE',
  'TIMEMACHINE_SHARE',
  'MULTIPROTOCOL_SHARE',
  'PRIVATE_DATASETS_SHARE',
  'TIME_LOCKED_SHARE',
  'FCP_SHARE',
  'VEEAM_REPOSITORY_SHARE',
];

/// An SMB share from `sharing.smb.query`.
class SmbShare {
  const SmbShare({
    required this.id,
    required this.name,
    required this.path,
    required this.enabled,
    required this.comment,
    required this.readOnly,
    required this.readOnlyKey,
    required this.browsable,
    required this.locked,
    this.purpose,
  });

  factory SmbShare.fromJson(Map<String, dynamic> json) {
    // 25.04 calls the read-only flag `ro`; 25.10 and newer call it `readonly`.
    final readOnlyKey = json.containsKey('readonly') ? 'readonly' : 'ro';
    return SmbShare(
      id: asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      path: (json['path'] ?? '').toString(),
      enabled: json['enabled'] != false,
      comment: (json['comment'] ?? '').toString(),
      readOnly: json[readOnlyKey] == true,
      readOnlyKey: readOnlyKey,
      browsable: json['browsable'] != false,
      locked: json['locked'] == true,
      purpose: json['purpose'] as String?,
    );
  }

  final int id;
  final String name;
  final String path;
  final bool enabled;
  final String comment;
  final bool readOnly;

  /// The field name this server uses for [readOnly].
  final String readOnlyKey;
  final bool browsable;

  /// The share's dataset is encrypted and locked.
  final bool locked;
  final String? purpose;
}

/// An NFS export from `sharing.nfs.query`.
class NfsShare {
  const NfsShare({
    required this.id,
    required this.path,
    required this.enabled,
    required this.comment,
    required this.readOnly,
    required this.networks,
    required this.hosts,
    required this.locked,
  });

  factory NfsShare.fromJson(Map<String, dynamic> json) => NfsShare(
    id: asInt(json['id']),
    path: (json['path'] ?? '').toString(),
    enabled: json['enabled'] != false,
    comment: (json['comment'] ?? '').toString(),
    readOnly: json['ro'] == true,
    networks: _strings(json['networks']),
    hosts: _strings(json['hosts']),
    locked: json['locked'] == true,
  );

  final int id;
  final String path;
  final bool enabled;
  final String comment;
  final bool readOnly;

  /// Allowed networks in CIDR form; empty means everyone.
  final List<String> networks;

  /// Allowed host names or addresses; empty means everyone.
  final List<String> hosts;
  final bool locked;
}

/// An iSCSI target from `iscsi.target.query`.
class IscsiTarget {
  const IscsiTarget({
    required this.id,
    required this.name,
    this.alias,
    this.mode,
  });

  factory IscsiTarget.fromJson(Map<String, dynamic> json) => IscsiTarget(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    alias: json['alias'] as String?,
    mode: json['mode'] as String?,
  );

  final int id;
  final String name;
  final String? alias;

  /// `ISCSI`, `FC` or `BOTH`.
  final String? mode;
}

/// An iSCSI extent (the zvol or file behind a LUN).
class IscsiExtent {
  const IscsiExtent({
    required this.id,
    required this.name,
    required this.type,
    required this.enabled,
    required this.readOnly,
    this.source,
  });

  factory IscsiExtent.fromJson(Map<String, dynamic> json) => IscsiExtent(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    type: (json['type'] ?? 'DISK').toString(),
    enabled: json['enabled'] != false,
    readOnly: json['ro'] == true,
    source: (json['type'] == 'FILE' ? json['path'] : json['disk']) as String?,
  );

  final int id;
  final String name;

  /// `DISK` (a zvol) or `FILE`.
  final String type;
  final bool enabled;
  final bool readOnly;

  /// The zvol (`zvol/tank/vm`) or file path.
  final String? source;
}

/// An NVMe-oF subsystem from `nvmet.subsys.query` (25.10 and newer).
class NvmetSubsystem {
  const NvmetSubsystem({
    required this.id,
    required this.name,
    required this.allowAnyHost,
    this.nqn,
  });

  factory NvmetSubsystem.fromJson(Map<String, dynamic> json) => NvmetSubsystem(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    nqn: json['subnqn'] as String?,
    allowAnyHost: json['allow_any_host'] == true,
  );

  final int id;
  final String name;
  final String? nqn;
  final bool allowAnyHost;
}

/// A network address subsystems are offered on, from `nvmet.port.query`.
class NvmetPort {
  const NvmetPort({
    required this.id,
    required this.transport,
    required this.address,
    required this.enabled,
    this.service,
  });

  factory NvmetPort.fromJson(Map<String, dynamic> json) => NvmetPort(
    id: asInt(json['id']),
    transport: (json['addr_trtype'] ?? '').toString(),
    address: (json['addr_traddr'] ?? '').toString(),
    service: json['addr_trsvcid']?.toString(),
    enabled: json['enabled'] != false,
  );

  final int id;

  /// `TCP`, `RDMA` or `FC`.
  final String transport;
  final String address;

  /// The port number; Fibre Channel has none.
  final String? service;
  final bool enabled;

  String get label {
    if (service == null) return '$transport · $address';
    final host = address.contains(':') ? '[$address]' : address;
    return '$transport · $host:$service';
  }
}

/// A zvol or file shared by a subsystem, from `nvmet.namespace.query`.
class NvmetNamespace {
  const NvmetNamespace({
    required this.id,
    required this.subsystemId,
    required this.type,
    required this.path,
    required this.enabled,
    required this.locked,
  });

  factory NvmetNamespace.fromJson(Map<String, dynamic> json) => NvmetNamespace(
    id: asInt(json['id']),
    subsystemId: asInt(asMap(json['subsys'])['id']),
    type: (json['device_type'] ?? '').toString(),
    path: (json['device_path'] ?? '').toString(),
    enabled: json['enabled'] != false,
    locked: json['locked'] == true,
  );

  final int id;
  final int subsystemId;

  /// `ZVOL` or `FILE`.
  final String type;

  /// `zvol/tank/vm` (spaces written as `+`) or `/mnt/tank/disk.img`.
  final String path;
  final bool enabled;
  final bool locked;

  bool get isZvol => type == 'ZVOL';

  /// The zvol's dataset name, or the file's path.
  String get source =>
      isZvol ? path.replaceFirst('zvol/', '').replaceAll('+', ' ') : path;

  String get name => source.split('/').last;
}

/// A computer that may be allowed to connect, from `nvmet.host.query`.
class NvmetHost {
  const NvmetHost({required this.id, required this.nqn});

  factory NvmetHost.fromJson(Map<String, dynamic> json) =>
      NvmetHost(id: asInt(json['id']), nqn: (json['hostnqn'] ?? '').toString());

  final int id;
  final String nqn;
}

/// Ties a port or host ([otherId]) to a subsystem.
typedef NvmetLink = ({int id, int subsystemId, int otherId});

/// Everything NVMe-oF. The lists are small, so one look reads them all.
class NvmetConfig {
  const NvmetConfig({
    required this.methods,
    required this.subsystems,
    required this.namespaces,
    required this.ports,
    required this.portLinks,
    required this.hosts,
    required this.hostLinks,
  });

  /// The `nvmet.*` methods this server offers this user.
  final Set<String> methods;
  final List<NvmetSubsystem> subsystems;
  final List<NvmetNamespace> namespaces;
  final List<NvmetPort> ports;
  final List<NvmetLink> portLinks;
  final List<NvmetHost> hosts;
  final List<NvmetLink> hostLinks;

  /// Whether `nvmet.[method]` may be called, e.g. `subsys.create`.
  bool can(String method) => methods.contains('nvmet.$method');
}

List<String> _strings(Object? value) => [
  if (value is List)
    for (final v in value) v.toString(),
];
