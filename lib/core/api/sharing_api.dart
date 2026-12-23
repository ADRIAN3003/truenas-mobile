import '../models/json.dart';
import '../models/sharing.dart';
import 'job_wait.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

enum ServiceAction { start, stop, restart }

/// Services and SMB, NFS, iSCSI and NVMe-oF shares.
class SharingApi {
  SharingApi(this._client, this._catalog);

  final JsonRpcClient _client;
  final MethodCatalog _catalog;

  Future<List<Map<String, dynamic>>> _query(String method) async => [
    for (final e in await _client.call(method) as List<dynamic>) asMap(e),
  ];

  Future<List<ServiceEntry>> services() async =>
      (await _query('service.query')).map(ServiceEntry.fromJson).toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName));

  /// Starts, stops or restarts [service] and waits until it is done.
  ///
  /// 25.10 and newer use the `service.control` job; 25.04 has
  /// `service.start`, `service.stop` and `service.restart` instead.
  Future<void> controlService(String service, ServiceAction action) async {
    final verb = action.name;
    if (await _catalog.has('service.control')) {
      final job = await _client.call('service.control', [
        verb.toUpperCase(),
        service,
        {'silent': false},
      ]);
      await waitForJob(_client, asInt(job));
    } else {
      await _client.call('service.$verb', [
        service,
        {'silent': false},
      ]);
    }
  }

  /// Turns starting on boot on or off.
  Future<void> setServiceAutostart(int id, bool enable) =>
      _client.call('service.update', [
        id,
        {'enable': enable},
      ]);

  Future<List<SmbShare>> smbShares() async =>
      (await _query('sharing.smb.query')).map(SmbShare.fromJson).toList();

  /// The purposes to choose from for a new share; empty before 25.10, whose
  /// `sharing.smb.presets` answers with other presets.
  Future<List<String>> smbPurposes() async {
    if (!await _catalog.has('sharing.smb.presets')) return const [];
    try {
      final presets = asMap(await _client.call('sharing.smb.presets'));
      if (!presets.containsKey('TIMEMACHINE_SHARE')) return const [];
      return [
        for (final purpose in smbSharePurposes)
          if (presets.containsKey(purpose)) purpose,
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> createSmbShare({
    required String name,
    required String path,
    String comment = '',
    String? purpose,
  }) => _client.call('sharing.smb.create', [
    {
      'name': name,
      'path': path,
      'comment': comment,
      // The server wants `options` with a purpose; empty takes its defaults.
      if (purpose != null && purpose != smbSharePurposes.first) ...{
        'purpose': purpose,
        'options': <String, Object?>{},
      },
    },
  ]);

  Future<void> updateSmbShare(int id, Map<String, Object?> changes) =>
      _client.call('sharing.smb.update', [id, changes]);

  Future<void> deleteSmbShare(int id) =>
      _client.call('sharing.smb.delete', [id]);

  Future<List<NfsShare>> nfsShares() async =>
      (await _query('sharing.nfs.query')).map(NfsShare.fromJson).toList();

  Future<void> createNfsShare({
    required String path,
    String comment = '',
    bool readOnly = false,
  }) => _client.call('sharing.nfs.create', [
    {'path': path, 'comment': comment, 'ro': readOnly},
  ]);

  Future<void> updateNfsShare(int id, Map<String, Object?> changes) =>
      _client.call('sharing.nfs.update', [id, changes]);

  Future<void> deleteNfsShare(int id) =>
      _client.call('sharing.nfs.delete', [id]);

  Future<List<IscsiTarget>> iscsiTargets() async =>
      (await _query('iscsi.target.query')).map(IscsiTarget.fromJson).toList();

  Future<List<IscsiExtent>> iscsiExtents() async =>
      (await _query('iscsi.extent.query')).map(IscsiExtent.fromJson).toList();

  /// Whether the server has NVMe over Fabrics (25.10 and newer).
  Future<bool> hasNvmet() => _catalog.has('nvmet.subsys.query');

  Future<List<NvmetSubsystem>> nvmetSubsystems() async =>
      (await _query('nvmet.subsys.query'))
          .map(NvmetSubsystem.fromJson)
          .toList();

  /// Reads everything at once, so a slow link waits for one round trip or
  /// two rather than a dozen.
  Future<NvmetConfig> nvmetConfig() async {
    final methods = {
      for (final found in await Future.wait([
        for (final service in const [
          'subsys',
          'namespace',
          'port',
          'port_subsys',
          'host',
          'host_subsys',
        ])
          _catalog.methodsOf('nvmet.$service'),
      ]))
        ...found,
    };
    Future<List<Map<String, dynamic>>> rows(String service) async =>
        methods.contains('nvmet.$service.query')
        ? await _query('nvmet.$service.query')
        : const [];
    final [
      subsystems,
      namespaces,
      ports,
      portLinks,
      hosts,
      hostLinks,
    ] = await Future.wait([
      rows('subsys'),
      rows('namespace'),
      rows('port'),
      rows('port_subsys'),
      rows('host'),
      rows('host_subsys'),
    ]);
    List<NvmetLink> links(List<Map<String, dynamic>> rows, String other) => [
      for (final row in rows)
        (
          id: asInt(row['id']),
          subsystemId: asInt(asMap(row['subsys'])['id']),
          otherId: asInt(asMap(row[other])['id']),
        ),
    ];

    return NvmetConfig(
      methods: methods,
      subsystems: subsystems.map(NvmetSubsystem.fromJson).toList(),
      namespaces: namespaces.map(NvmetNamespace.fromJson).toList(),
      ports: ports.map(NvmetPort.fromJson).toList(),
      portLinks: links(portLinks, 'port'),
      hosts: hosts.map(NvmetHost.fromJson).toList(),
      hostLinks: links(hostLinks, 'host'),
    );
  }

  Future<int> _create(String method, Map<String, Object?> data) async =>
      asInt(asMap(await _client.call(method, [data]))['id']);

  /// Returns the new subsystem's id. The server derives its NQN from [name].
  Future<int> createNvmetSubsystem(String name) =>
      _create('nvmet.subsys.create', {'name': name});

  Future<void> updateNvmetSubsystem(int id, Map<String, Object?> changes) =>
      _client.call('nvmet.subsys.update', [id, changes]);

  /// Also drops its namespaces, port and host links. Zvols and files stay.
  Future<void> deleteNvmetSubsystem(int id) =>
      _client.call('nvmet.subsys.delete', [
        id,
        {'force': true},
      ]);

  /// Unused zvols as path (`zvol/tank/vm`) to description, or null when the
  /// server can't list them.
  Future<Map<String, String>?> nvmetZvolChoices() async =>
      await _catalog.has('iscsi.extent.disk_choices')
      ? asMap(await _client.call('iscsi.extent.disk_choices'))
            .map((path, label) => MapEntry(path, '$label'))
      : null;

  /// Shares [path]: a zvol, or a file, which the server creates with
  /// [fileSize] bytes when it does not exist yet.
  Future<void> addNvmetNamespace(
    int subsystemId, {
    required bool zvol,
    required String path,
    int? fileSize,
  }) => _create('nvmet.namespace.create', {
    'subsys_id': subsystemId,
    'device_type': zvol ? 'ZVOL' : 'FILE',
    'device_path': path,
    'filesize': ?fileSize,
  });

  Future<void> setNvmetNamespaceEnabled(int id, bool enabled) =>
      _client.call('nvmet.namespace.update', [
        id,
        {'enabled': enabled},
      ]);

  /// Stops sharing; the zvol or file stays.
  Future<void> removeNvmetNamespace(int id) =>
      _client.call('nvmet.namespace.delete', [id]);

  /// Addresses a new TCP port can listen on. Only fixed addresses are
  /// listed, so a server on DHCP may answer with none.
  Future<Map<String, String>> nvmetPortAddresses() async =>
      asMap(await _client.call('nvmet.port.transport_address_choices', ['TCP']))
          .map((address, label) => MapEntry(address, '$label'));

  Future<int> createNvmetPort(String address, int port) => _create(
    'nvmet.port.create',
    {'addr_trtype': 'TCP', 'addr_traddr': address, 'addr_trsvcid': port},
  );

  Future<void> addNvmetPort(int subsystemId, int portId) => _create(
    'nvmet.port_subsys.create',
    {'port_id': portId, 'subsys_id': subsystemId},
  );

  Future<void> removeNvmetPort(int linkId) =>
      _client.call('nvmet.port_subsys.delete', [linkId]);

  Future<int> createNvmetHost(String nqn) =>
      _create('nvmet.host.create', {'hostnqn': nqn});

  Future<void> addNvmetHost(int subsystemId, int hostId) => _create(
    'nvmet.host_subsys.create',
    {'host_id': hostId, 'subsys_id': subsystemId},
  );

  Future<void> removeNvmetHost(int linkId) =>
      _client.call('nvmet.host_subsys.delete', [linkId]);
}
