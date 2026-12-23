import '../models/containers.dart';
import '../models/job.dart';
import '../models/json.dart';
import 'job_wait.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

/// NIC parents, grouped as `container.device.nic_attach_choices` gives them.
typedef NicChoices = ({List<String> bridges, List<String> macvlans});

/// Managing `container.*` containers (26 and newer): details, create, edit,
/// delete and devices. Listing, start, stop and the shell are in
/// `WorkloadsApi`, which also covers 25.x.
class ContainersApi {
  ContainersApi(this._client, this._catalog);

  final JsonRpcClient _client;
  final MethodCatalog _catalog;

  Future<bool> canCreate() async =>
      await _catalog.has('container.create') &&
      await _catalog.has('container.image.query_registry') &&
      await _catalog.has('container.pool_choices');

  Future<bool> canEdit() => _catalog.has('container.update');

  Future<bool> canDelete() => _catalog.has('container.delete');

  /// The device kinds that can be added here; empty when devices cannot be
  /// changed.
  Future<List<ContainerDeviceType>> addableDevices() async {
    if (!await _catalog.has('container.device.create') ||
        !await _catalog.has('container.device.update') ||
        !await _catalog.has('container.device.delete')) {
      return const [];
    }
    return [
      ContainerDeviceType.nic,
      ContainerDeviceType.filesystem,
      if (await _catalog.has('container.device.gpu_choices'))
        ContainerDeviceType.gpu,
      if (await _catalog.has('container.device.usb_choices'))
        ContainerDeviceType.usb,
    ];
  }

  /// One container, or null when it is gone.
  Future<ContainerDetails?> container(int id) async {
    final rows = await _client.call('container.query', [
      [
        ['id', '=', id],
      ],
    ]) as List<dynamic>;
    return rows.isEmpty ? null : ContainerDetails.fromJson(asMap(rows.first));
  }

  /// Every image of the registry, by name. The server downloads the list from
  /// the internet, so this can fail on an offline NAS.
  Future<List<ContainerImage>> images() async => [
    for (final e
        in await _client.call('container.image.query_registry') as List)
      ContainerImage.fromJson(asMap(e)),
  ]..sort((a, b) => a.name.compareTo(b.name));

  /// Pools that can hold a container.
  Future<List<String>> pools() async =>
      asMap(await _client.call('container.pool_choices')).keys.toList()..sort();

  /// The pool set in the server's container settings, if any.
  Future<String?> preferredPool() async {
    try {
      if (!await _catalog.has('lxc.config')) return null;
      return asMap(await _client.call('lxc.config'))['preferred_pool']
          as String?;
    } catch (_) {
      return null;
    }
  }

  /// Creates a container from [image] and, with [addNic], gives it a network
  /// adapter: the server adds none by itself. Downloading the image takes a
  /// while, reported through [onProgress].
  ///
  /// Throws when the container was not created. Returns the error when it was
  /// created but the adapter could not be added.
  Future<Object?> create({
    required ContainerSettings settings,
    required String pool,
    required String image,
    required String version,
    bool addNic = true,
    String? nicAttach,
    void Function(double? percent, String text)? onProgress,
  }) async {
    final job = asInt(
      await _client.call('container.create', [
        {
          ...settings.toPayload(),
          'pool': pool,
          'image': {'name': image, 'version': version},
        },
      ]),
    );
    final result = await waitForJob(
      _client,
      job,
      timeout: const Duration(hours: 1),
      // A phone drops its socket while a download runs; ride out a minute.
      poll: const Duration(seconds: 1),
      retries: 60,
      onUpdate: (TrueNasJob job) =>
          onProgress?.call(job.percent, job.progressText),
    );
    if (!addNic) return null;
    try {
      await createDevice(asInt(asMap(result)['id']), {
        'dtype': ContainerDeviceType.nic.value,
        'type': 'VIRTIO',
        // Null picks the server's default bridge.
        'nic_attach': nicAttach,
      });
      return null;
    } catch (error) {
      return error;
    }
  }

  /// Applies [changes]; they take effect the next time it starts. Renaming
  /// needs it stopped.
  Future<void> update(int id, Map<String, dynamic> changes) async {
    if (changes.isEmpty) return;
    await _client.call('container.update', [id, changes]);
  }

  /// Deletes a container and its dataset. [force] stops a running one first;
  /// [recursive] also destroys its snapshots and child datasets, without which
  /// the server refuses a container that has any.
  Future<void> delete(
    int id, {
    bool force = false,
    bool recursive = false,
  }) async {
    final job = asInt(
      await _client.call('container.delete', [
        id,
        {'force': force, 'recursive': recursive},
      ]),
    );
    await waitForJob(_client, job, timeout: const Duration(minutes: 5));
  }

  Future<void> createDevice(int containerId, Map<String, dynamic> attributes) =>
      _client.call('container.device.create', [
        {'container': containerId, 'attributes': attributes},
      ]);

  Future<void> updateDevice(int id, Map<String, dynamic> attributes) =>
      _client.call('container.device.update', [
        id,
        {'attributes': attributes},
      ]);

  /// The server refuses while the container runs.
  Future<void> deleteDevice(int id) =>
      _client.call('container.device.delete', [id]);

  /// Bridges and interfaces a network adapter can use; empty when the server
  /// cannot say.
  Future<NicChoices> nicChoices() async {
    try {
      final result = asMap(
        await _client.call('container.device.nic_attach_choices'),
      );
      List<String> names(String key) => [
        for (final n in result[key] as List<dynamic>? ?? const []) '$n',
      ];
      return (bridges: names('BRIDGE'), macvlans: names('MACVLAN'));
    } catch (_) {
      return (bridges: const <String>[], macvlans: const <String>[]);
    }
  }

  /// PCI address to vendor (`AMD`, `INTEL`, `NVIDIA`) of the free GPUs.
  Future<Map<String, String>> gpuChoices() async {
    final result = asMap(await _client.call('container.device.gpu_choices'));
    return {for (final e in result.entries) e.key: '${e.value}'};
  }

  /// Device name to description of the USB devices free to pass through.
  Future<Map<String, String>> usbChoices() async {
    final result = asMap(await _client.call('container.device.usb_choices'));
    return {
      for (final MapEntry(:key, :value) in result.entries)
        if (asMap(value)['available'] != false)
          key: (asMap(value)['description'] ?? key).toString(),
    };
  }
}
