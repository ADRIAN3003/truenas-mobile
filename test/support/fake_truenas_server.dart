import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A tiny stand-in for the TrueNAS middleware: serves `/api/versions` and a
/// JSON-RPC WebSocket at `/api/<version>` answering a few methods.
class FakeTrueNasServer {
  FakeTrueNasServer._(this._server, this.versions);

  static Future<FakeTrueNasServer> start({
    List<String>? versions = const ['v24.10', 'v25.04.2', 'v25.10.5'],
    SecurityContext? tls,

    /// A fixed port, to come up where a stopped server was.
    int port = 0,
  }) async {
    final server = tls == null
        ? await HttpServer.bind(InternetAddress.loopbackIPv4, port)
        : await HttpServer.bindSecure(InternetAddress.loopbackIPv4, port, tls);
    final fake = FakeTrueNasServer._(server, versions);
    server.listen(fake._handle);
    return fake;
  }

  final HttpServer _server;

  /// Served at `/api/versions`; null answers 404.
  final List<String>? versions;

  String username = 'truenas_admin';
  String password = 'secret';
  String apiKey = '1-abcdef';
  String? otp;

  /// Alerts served by `alert.list`; `alert.dismiss` and `alert.restore`
  /// change them.
  final alerts = <Map<String, dynamic>>[
    {
      'uuid': 'a1',
      'level': 'CRITICAL',
      'klass': 'PoolStatus',
      'formatted': 'Pool tank state is <b>DEGRADED</b>',
      'dismissed': false,
      'datetime': {r'$date': 1760000000000},
    },
    {
      'uuid': 'a2',
      'level': 'INFO',
      'klass': 'Update',
      'formatted': 'An update is available',
      'dismissed': true,
      'datetime': {r'$date': 1760000000000},
    },
  ];

  /// Served by `alert.list_categories`: the kinds of alert, by category.
  final alertCategories = <Map<String, dynamic>>[
    {
      'id': 'STORAGE',
      'title': 'Storage',
      'classes': [
        {'id': 'PoolStatus', 'title': 'Pool Status', 'level': 'CRITICAL'},
        {'id': 'ScrubPaused', 'title': 'Scrub Paused', 'level': 'WARNING'},
      ],
    },
  ];

  /// Service that holds snapshot methods: `pool.snapshot` (25.10+) or
  /// `zfs.snapshot` (25.04).
  String snapshotService = 'pool.snapshot';

  /// Whether the snapshot service offers `clone`.
  bool snapshotClone = true;

  /// Every method call received, with its params.
  final calls = <(String, List<dynamic>)>[];

  /// Whether the server has `auth.generate_onetime_password`.
  bool oneTimePasswords = true;

  /// The update profile in `update.config` (25.10 and newer).
  String updateProfile = 'GENERAL';

  /// Datasets served by `pool.dataset.query`; create and delete change them.
  final datasets = <Map<String, dynamic>>[
    _dataset('tank', 1000, 3000),
    _dataset('tank/media', 800, 3000),
    _dataset('tank/vm', 100, 3000, volume: true),
  ];

  /// Snapshots served by the snapshot service's `query`.
  final snapshots = <Map<String, dynamic>>[
    _snapshot('tank/media@auto-1', 1760000000000),
    _snapshot('tank/media@auto-2', 1760100000000),
  ];

  /// Pools served by `pool.query`.
  List<Map<String, dynamic>> pools = [samplePool];

  /// Behave like 25.04: no `service.control`, no NVMe-oF, SMB `ro` field.
  bool legacy = false;

  /// The NVMe-oF tables by service, served unless [legacy].
  final nvmet = <String, List<Map<String, dynamic>>>{
    'subsys': [
      {
        'id': 1,
        'name': 'fast',
        'subnqn': 'nqn.2011-06.com.truenas:uuid:1:fast',
        'allow_any_host': false,
      },
    ],
    'namespace': [],
    'port': [
      {
        'id': 1,
        'addr_trtype': 'TCP',
        'addr_traddr': '192.168.1.10',
        'addr_trsvcid': 4420,
        'enabled': true,
      },
    ],
    'port_subsys': [],
    'host': [],
    'host_subsys': [],
  };

  /// A user who may look at NVMe-oF but not change it.
  bool nvmetReadOnly = false;

  /// Set to make NVMe-oF `create` calls fail with this reason.
  String? nvmetRejection;

  /// What `nvmet.port.transport_address_choices` lists.
  Map<String, String> nvmetAddresses = {'192.168.1.10': '192.168.1.10'};

  Object? _nvmet(String method, List<dynamic> params) {
    final [_, service, verb] = method.split('.');
    if (verb == 'transport_address_choices') return nvmetAddresses;
    final rows = nvmet[service]!;
    switch (verb) {
      case 'query':
        return rows;
      case 'create':
        final data = params.first as Map<String, dynamic>;
        rows.add({
          'id': rows.fold(0, (m, r) => m > r['id'] ? m : r['id'] as int) + 1,
          if (service == 'subsys') ...{
            'subnqn': 'nqn.2011-06.com.truenas:uuid:1:${data['name']}',
            'allow_any_host': false,
          },
          if (service == 'namespace') 'enabled': true,
          ...data,
          for (final ref in ['subsys', 'port', 'host'])
            if (data['${ref}_id'] != null) ref: {'id': data['${ref}_id']},
        });
        return rows.last;
      case 'update':
        final row = rows.firstWhere((r) => r['id'] == params[0]);
        return row..addAll(params[1] as Map<String, dynamic>);
      default:
        rows.removeWhere((r) => r['id'] == params[0]);
        if (service == 'subsys') {
          for (final other in ['namespace', 'port_subsys', 'host_subsys']) {
            nvmet[other]!.removeWhere(
              (r) => (r['subsys'] as Map)['id'] == params[0],
            );
          }
        }
        return true;
    }
  }

  /// Behave like 27 where the answers differ: snapshots carry only the
  /// properties asked for, with `creation` in seconds, and the NIC choices
  /// are grouped by kind.
  bool v27 = false;

  /// Offer `reporting.*` (history charts). `legacy` gives the 25.04 names
  /// (`netdata_graphs`, `netdata_get_data`), otherwise `graphs`, `get_data`.
  bool reporting = true;

  /// Whether the server has the `smart.test` methods.
  bool smart = true;

  /// The self-test log of `sda`, newest first.
  List<Map<String, dynamic>> smartTests = [
    {
      'num': 1,
      'description': 'Short offline',
      'status': 'SUCCESS',
      'status_verbose': 'Completed without error',
      'remaining': 0,
      'lifetime': 12345,
      'lba_of_first_error': null,
    },
    {
      'num': 2,
      'description': 'Extended offline',
      'status': 'FAILED',
      'status_verbose': 'Completed: read failure',
      'remaining': 10,
      'lifetime': 12000,
      'lba_of_first_error': 4096,
    },
  ];

  /// Whether the server has `disk.smart_attributes`.
  bool smartAttributes = true;

  /// The attribute table of `sda`, as smartctl prints it.
  List<Map<String, dynamic>> smartAttributeRows = [
    _attribute(5, 'Reallocated_Sector_Ct', 100, 36, 0),
    _attribute(9, 'Power_On_Hours', 90, 0, 12345, string: '12345'),
    _attribute(197, 'Current_Pending_Sector', 100, 0, 0),
    _attribute(198, 'Offline_Uncorrectable', 100, 0, 0),
  ];

  static Map<String, dynamic> _attribute(
    int id,
    String name,
    int value,
    int thresh,
    int raw, {
    String? string,
    String whenFailed = '',
  }) => {
    'id': id,
    'name': name,
    'value': value,
    'worst': value,
    'thresh': thresh,
    'when_failed': whenFailed,
    'raw': {'value': raw, 'string': string ?? '$raw'},
  };

  /// Percent done of the self-test running on `sda`, null when none runs.
  double? smartProgress;

  /// Set to make `smart.test.manual_test` answer with this error.
  String? smartRejection;

  /// Graphs whose `get_data` answers with an error.
  final failingGraphs = <String>{};

  /// Graphs the server does not list, e.g. `cputemp` on a VM.
  final hiddenGraphs = <String>{};

  /// A user who may look at the update settings but not change them.
  bool updateReadOnly = false;

  /// `update.profile_choices` answers with an error, as when the NAS is
  /// offline.
  bool failingProfileChoices = false;

  /// What `disk.temperatures` answers, in Celsius.
  final temperatures = <String, num?>{'sda': 34, 'nvme0n1': null};

  /// `pool.query` answers with an error instead of the pools.
  bool failingPools = false;

  /// `core.subscribe` refuses `reporting.realtime`.
  bool failingRealtime = false;

  /// Services served by `service.query`; control calls change their state.
  final services = <Map<String, dynamic>>[
    {
      'id': 1,
      'service': 'cifs',
      'enable': true,
      'state': 'RUNNING',
      'pids': [],
    },
    {
      'id': 2,
      'service': 'nfs',
      'enable': false,
      'state': 'STOPPED',
      'pids': [],
    },
    {'id': 3, 'service': 'ssh', 'enable': true, 'state': 'RUNNING', 'pids': []},
  ];

  /// SMB shares served by `sharing.smb.query`.
  late final smbShares = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'media',
      'path': '/mnt/tank/media',
      'enabled': true,
      'comment': 'Movies',
      legacy ? 'ro' : 'readonly': false,
      'browsable': true,
      'locked': false,
      'purpose': 'DEFAULT_SHARE',
    },
  ];

  /// Object storage, offered when [v27].
  final s3Buckets = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'backups',
      'dataset': 'tank/backups',
      'layout': 'BUCKET',
      'enabled': true,
      'owner': 'alice',
      'versioning': 'OFF',
      'object_lock': false,
      'locked': false,
    },
  ];
  final s3Keys = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'laptop',
      'username': 'alice',
      'access_key': 'AKIAEXAMPLEKEY000001',
      'enabled': true,
      'expires_at': null,
      'status': 'ENABLED',
    },
  ];
  List<Map<String, dynamic>> s3Listeners = [];

  final webshares = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'files',
      'path': '/mnt/tank/media',
      'enabled': true,
      'is_home_base': false,
      'locked': false,
    },
  ];

  /// Features `truenas.entitlements.check` refuses.
  final unlicensed = <String>{};

  /// NFS exports served by `sharing.nfs.query`.
  final nfsShares = <Map<String, dynamic>>[
    {
      'id': 1,
      'path': '/mnt/tank/media',
      'enabled': true,
      'comment': '',
      'ro': true,
      'networks': ['192.168.1.0/24'],
      'hosts': [],
      'locked': false,
    },
  ];

  /// Apps served by `app.query`; actions change their state.
  final apps = <Map<String, dynamic>>[
    {
      'name': 'jellyfin',
      'id': 'jellyfin',
      'state': 'RUNNING',
      'human_version': '10.10.7_1.2.3',
      'version': '1.2.3',
      'latest_version': '1.2.4',
      'upgrade_available': true,
      'image_updates_available': false,
      'custom_app': false,
      'metadata': {'title': 'Jellyfin', 'name': 'jellyfin', 'train': 'stable'},
      'active_workloads': {
        'containers': 1,
        'images': ['jellyfin/jellyfin:10.10.7'],
      },
      'portals': {'Web UI': 'http://nas:30013/'},
      'notes': null,
    },
  ];

  /// Apps whose `app.upgrade` fails.
  final failingUpgrades = <String>{};

  /// Whether the server has the app catalog (`app.available`, `app.create`,
  /// `app.update`, `app.config`, `catalog.*`, `docker.status`).
  bool catalog = true;

  /// Whether the server lets VMs be created, changed and deleted
  /// (`vm.create`, `vm.update`, `vm.delete`, `vm.device.*`).
  bool vmEditor = true;

  /// Whether `vm.bootloader_ovmf_choices` is there to pick a Secure Boot
  /// firmware from.
  bool secureBootFirmware = true;

  /// What `docker.status` reports.
  String dockerStatus = 'RUNNING';

  /// Served by `app.available`.
  final catalogApps = <Map<String, dynamic>>[
    {
      'name': 'jellyfin',
      'title': 'Jellyfin',
      'train': 'stable',
      'description': 'A free media server.',
      'categories': ['media'],
      'latest_version': '1.2.4',
      'latest_human_version': '10.10.7_1.2.4',
      'installed': true,
      'healthy': true,
    },
    {
      'name': 'plex',
      'title': 'Plex',
      'train': 'stable',
      'description': 'Stream your media anywhere.',
      'categories': ['media', 'streaming'],
      'latest_version': '2.0.1',
      'latest_human_version': '1.41.0_2.0.1',
      'installed': false,
      'healthy': true,
    },
    {
      'name': 'nextcloud',
      'title': 'Nextcloud',
      'train': 'community',
      'description': 'Files, calendar and contacts.',
      'categories': ['productivity'],
      'latest_version': '3.1.0',
      'installed': false,
      'healthy': true,
    },
  ];

  /// `catalog.get_app_details` answers by app name.
  late final catalogDetails = <String, Map<String, dynamic>>{
    'plex': {
      ...catalogApps[1],
      'versions': {
        '2.0.1': {
          'version': '2.0.1',
          'human_version': '1.41.0_2.0.1',
          'schema': plexSchema(),
        },
        '1.9.0': {
          'version': '1.9.0',
          'human_version': '1.40.0_1.9.0',
          'schema': plexSchema(),
        },
      },
    },
    'jellyfin': {
      ...catalogApps[0],
      'versions': {
        '1.2.3': {
          'version': '1.2.3',
          'human_version': '10.10.7_1.2.3',
          'schema': plexSchema(),
        },
      },
    },
  };

  /// The install form of the sample Plex app.
  static Map<String, dynamic> plexSchema() => {
    'groups': [
      {'name': 'Application Configuration', 'description': 'Configure Plex'},
      {'name': 'Storage Configuration', 'description': ''},
    ],
    'questions': [
      {
        'variable': 'claim_token',
        'label': 'Claim token',
        'group': 'Application Configuration',
        'schema': {'type': 'string', 'default': '', 'private': true},
      },
      {
        'variable': 'timezone',
        'label': 'Timezone',
        'group': 'Application Configuration',
        'schema': {
          'type': 'string',
          'default': 'UTC',
          'enum': [
            {'value': 'UTC', 'description': 'UTC'},
            {'value': 'Europe/Budapest', 'description': 'Europe/Budapest'},
          ],
        },
      },
      {
        'variable': 'enable_logs',
        'label': 'Verbose logs',
        'group': 'Application Configuration',
        'schema': {
          'type': 'boolean',
          'default': false,
          'show_subquestions_if': true,
          'subquestions': [
            {
              'variable': 'log_level',
              'label': 'Log level',
              'group': 'Application Configuration',
              'schema': {
                'type': 'string',
                'default': 'info',
                'enum': [
                  {'value': 'info', 'description': 'Info'},
                  {'value': 'debug', 'description': 'Debug'},
                ],
              },
            },
          ],
        },
      },
      {
        'variable': 'network',
        'label': 'Networking',
        'group': 'Application Configuration',
        'schema': {
          'type': 'dict',
          'attrs': [
            {
              'variable': 'web_port',
              'label': 'Web port',
              'schema': {
                'type': 'int',
                'default': 32400,
                'required': true,
                'min': 9000,
                'max': 65535,
              },
            },
          ],
        },
      },
      {
        'variable': 'extra_env',
        'label': 'Environment variables',
        'group': 'Application Configuration',
        'schema': {
          'type': 'list',
          'default': [],
          'items': [
            {
              'variable': 'env',
              'label': 'Variable',
              'schema': {
                'type': 'dict',
                'attrs': [
                  {
                    'variable': 'name',
                    'label': 'Name',
                    'schema': {'type': 'string', 'required': true},
                  },
                  {
                    'variable': 'value',
                    'label': 'Value',
                    'schema': {'type': 'string', 'default': ''},
                  },
                ],
              },
            },
          ],
        },
      },
      {
        'variable': 'storage',
        'label': 'Data storage',
        'group': 'Storage Configuration',
        'schema': {
          'type': 'dict',
          'attrs': [
            {
              'variable': 'type',
              'label': 'Type',
              'schema': {
                'type': 'string',
                'default': 'ix_volume',
                'enum': [
                  {'value': 'ix_volume', 'description': 'ixVolume'},
                  {'value': 'host_path', 'description': 'Host path'},
                ],
              },
            },
            {
              'variable': 'host_path',
              'label': 'Host path',
              'schema': {
                'type': 'path',
                'required': true,
                'show_if': [
                  ['type', '=', 'host_path'],
                ],
              },
            },
          ],
        },
      },
    ],
  };

  /// `app.config` by instance name.
  final appConfigs = <String, Map<String, dynamic>>{
    'jellyfin': {
      'claim_token': '',
      'timezone': 'UTC',
      'enable_logs': false,
      'log_level': 'info',
      'network': {'web_port': 30013},
      'extra_env': [
        {'name': 'LANG', 'value': 'C'},
      ],
      'storage': {'type': 'ix_volume'},
    },
  };

  /// The `app.create` requests received.
  final appCreates = <Map<String, dynamic>>[];

  /// The `app.update` requests received: the app and what was sent.
  final appUpdates = <(String, Map<String, dynamic>)>[];

  /// How the job of `app.create` and `app.update` stands: SUCCESS, RUNNING
  /// (still pulling images) or FAILED (the server refused the values).
  String appJobState = 'SUCCESS';

  /// Times `catalog.sync` ran.
  int catalogSyncs = 0;

  /// When true a `core.bulk` job over apps stays RUNNING, changing nothing,
  /// until [finishBulk] runs it.
  bool holdBulk = false;

  /// Calls to `core.bulk`: the method and the argument lists.
  final bulkCalls = <(String, List<dynamic>)>[];

  /// VMs served by `vm.query`.
  final vms = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'win11',
      'description': 'Gaming',
      'vcpus': 1,
      'cores': 4,
      'threads': 2,
      'memory': 8192,
      'min_memory': null,
      'autostart': false,
      'time': 'LOCAL',
      'bootloader': 'UEFI',
      'cpu_mode': 'CUSTOM',
      'cpu_model': null,
      'shutdown_timeout': 90,
      'hide_from_msr': false,
      'ensure_display_device': true,
      'hyperv_enlightenments': false,
      'status': {'state': 'STOPPED', 'pid': null, 'domain_state': 'SHUTOFF'},
    },
  ];

  /// The zvols `vm.device.disk_choices` offers.
  final diskChoices = <String, String>{'/dev/zvol/tank/win11': 'tank/win11'};

  /// Devices of the VMs, served by `vm.device.query`.
  final vmDevices = <Map<String, dynamic>>[
    {
      'id': 10,
      'vm': 1,
      'order': 1001,
      'attributes': {
        'dtype': 'DISK',
        'path': '/dev/zvol/tank/win11',
        'type': 'AHCI',
        'iotype': 'THREADS',
      },
    },
    {
      'id': 11,
      'vm': 1,
      'order': 1002,
      'attributes': {
        'dtype': 'NIC',
        'type': 'E1000',
        'nic_attach': 'enp1s0',
        'mac': '00:a0:98:11:22:33',
      },
    },
  ];

  /// Containers: `container.query` rows, or `virt.instance.query` rows
  /// when [legacy].
  late final containers = <Map<String, dynamic>>[
    if (legacy)
      {
        'id': 'debian',
        'name': 'debian',
        'type': 'CONTAINER',
        'status': 'RUNNING',
        'autostart': true,
        'image': {'os': 'Debian', 'release': 'bookworm'},
      }
    else
      {
        'id': 3,
        'name': 'debian',
        'description': 'Build box',
        'autostart': true,
        'status': {'state': 'RUNNING', 'pid': 42, 'domain_state': 'RUNNING'},
        'dataset': 'tank/.truenas_containers/containers/debian',
        'memory': null,
        'cpuset': null,
        'time': 'LOCAL',
        'shutdown_timeout': 90,
        'idmap': {'type': 'DEFAULT'},
        'devices': <Map<String, dynamic>>[
          {
            'id': 20,
            'container': 3,
            'attributes': {
              'dtype': 'NIC',
              'type': 'VIRTIO',
              'nic_attach': 'truenasbr0',
              'mac': '00:a0:98:44:55:66',
              'trust_guest_rx_filters': false,
            },
          },
        ],
      },
  ];

  /// Whether the server can create, change and delete `container.*`
  /// containers and their devices, beyond listing them (26+ only).
  bool containerManagement = true;

  /// `container.create` jobs stay running until [finishContainerCreate].
  bool holdContainerCreate = false;

  /// When set, `container.create` jobs fail with it.
  String? containerCreateError;

  /// The containers have snapshots, so only a recursive delete works.
  bool containerHasSnapshots = false;

  /// Images served by `container.image.query_registry`.
  final containerImages = <Map<String, dynamic>>[
    {
      'name': 'alpine:3.21:amd64:default',
      'versions': [
        {'version': '20261201_13:00'},
        {'version': '20261220_13:00'},
      ],
    },
    {
      'name': 'ubuntu:noble:amd64:cloud',
      'versions': [
        {'version': '20261219_07:42'},
      ],
    },
    {
      'name': 'ubuntu:noble:arm64:default',
      'versions': [
        {'version': '20261219_07:42'},
      ],
    },
  ];

  final _heldContainers = <int>[];

  /// Finishes the jobs held by [holdContainerCreate].
  void finishContainerCreate() {
    for (final id in _heldContainers) {
      _finishedJobs[id]!['state'] = 'SUCCESS';
    }
    _heldContainers.clear();
  }

  Map<String, dynamic> _container(Object? id) =>
      containers.firstWhere((c) => c['id'] == id);

  List<Map<String, dynamic>> _devicesOf(Map<String, dynamic> container) =>
      container['devices'] as List<Map<String, dynamic>>;

  /// `container.create`: adds the container unless the job fails.
  int _createContainer(Map<String, dynamic> data) {
    final job = _nextJobId++;
    final id =
        containers.fold<int>(
          0,
          (m, c) => (c['id'] as int) > m ? c['id'] as int : m,
        ) +
        1;
    final row = <String, dynamic>{
      ...data,
      'id': id,
      'status': {'state': 'STOPPED', 'pid': null},
      'dataset':
          '${data['pool']}/.truenas_containers/containers/${data['name']}',
      'idmap': {'type': 'DEFAULT'},
      'devices': <Map<String, dynamic>>[],
    };
    final error = containerCreateError;
    if (error == null) containers.add(row);
    _finishedJobs[job] = {
      'id': job,
      'state': error != null
          ? 'FAILED'
          : holdContainerCreate
          ? 'RUNNING'
          : 'SUCCESS',
      'progress': {'percent': 40, 'description': 'Downloading image: 12.0MB'},
      'result': error == null ? row : null,
      'error': error,
    };
    if (error == null && holdContainerCreate) _heldContainers.add(job);
    return job;
  }

  /// Users served by `user.query`; create, update and delete change them.
  final users = <Map<String, dynamic>>[
    {
      'id': 1,
      'uid': 0,
      'username': 'root',
      'full_name': 'root',
      'builtin': true,
      'locked': false,
      'smb': false,
      'local': true,
    },
    {
      'id': 70,
      'uid': 3000,
      'username': 'alice',
      'full_name': 'Alice Smith',
      'builtin': false,
      'locked': false,
      'smb': true,
      'local': true,
      'twofactor_auth_configured': true,
      'email': null,
      'shell': '/usr/bin/bash',
      'sshpubkey': null,
      'group': {'id': 40, 'bsdgrp_gid': 3000, 'bsdgrp_group': 'alice'},
      'groups': <int>[],
    },
  ];

  /// Login shells offered by `user.shell_choices`; empty hides the method.
  final shellChoices = <String, String>{
    '/usr/bin/bash': 'bash',
    '/usr/bin/zsh': 'zsh',
  };

  /// Groups served by `group.query`.
  final groups = <Map<String, dynamic>>[
    {
      'id': 40,
      'gid': 3000,
      'name': 'alice',
      'builtin': false,
      'users': [70],
      'local': true,
    },
    {
      'id': 42,
      'gid': 3002,
      'name': 'media',
      'builtin': false,
      'users': <int>[],
      'local': true,
    },
  ];

  /// API keys served by `api_key.query`.
  final apiKeys = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'home-assistant',
      'username': 'truenas_admin',
      'revoked': false,
      'created_at': {r'$date': 1760000000000},
      'expires_at': null,
    },
  ];

  /// Boot environments served by `boot.environment.query`.
  final bootEnvironments = <Map<String, dynamic>>[
    {
      'id': '25.10.6',
      'active': false,
      'activated': false,
      'keep': false,
      'can_activate': true,
      'used_bytes': 3000000000,
      'created': {r'$date': 1750000000000},
    },
    {
      'id': '25.10.7',
      'active': true,
      'activated': true,
      'keep': false,
      'can_activate': true,
      'used_bytes': 3200000000,
      'created': {r'$date': 1760000000000},
    },
  ];

  /// Version offered by the update check, or null when up to date.
  String? availableUpdate = '25.10.8';

  /// An update is installed and waits for a restart.
  bool rebootRequired = false;

  /// Token handed out by `auth.generate_token` and accepted by `/websocket/shell/`.
  String shellToken = 'shell-token';
  List<dynamic>? shellTokenParams;

  /// Refuse every shell, as for a user without web shell access.
  bool shellDenied = false;
  Map<String, dynamic>? shellOptions;

  /// Every shell the app asked for, oldest first.
  final shellAttempts = <Map<String, dynamic>>[];

  /// Shells missing from the container: asking for one prints the container
  /// runtime's error and ends the shell. A request without a `command` asks
  /// for `/bin/bash`, the server's default.
  final missingShells = <String>{};
  final shellInput = StringBuffer();
  final shellResizes = <List<dynamic>>[];

  /// What `core.get_methods` returns without a service filter.
  final methodDocs = <String, dynamic>{
    'system.info': {
      'description': 'Returns basic system information.',
      'job': false,
      'filterable': false,
      'roles': ['READONLY_ADMIN'],
      'accepts': [],
      'returns': [
        {'type': 'object', 'title': 'system_info'},
      ],
    },
    'pool.query': {
      'description': 'Query pools.\n\nLonger details.',
      'job': false,
      'filterable': true,
      'accepts': [
        {
          'type': 'array',
          '_name_': 'filters',
          '_required_': false,
          'default': [],
        },
        {
          'type': 'object',
          '_name_': 'options',
          '_required_': false,
          'default': {},
        },
      ],
    },
    'test.fail': {
      'description': 'Always fails validation.',
      'job': false,
      'accepts': [
        {'type': 'string', '_name_': 'name', '_required_': true},
      ],
    },
    'test.job': {
      'description': 'Runs a job.',
      'job': true,
      'accepts': [
        {
          '_name_': 'mode',
          '_required_': true,
          'anyOf': [
            {'const': 'FAST'},
            {'const': 'SLOW'},
          ],
        },
        {'type': 'boolean', '_name_': 'force', '_required_': false},
      ],
    },
    'user.update': {
      'description': 'Update a user.',
      'job': false,
      'accepts': [
        {'type': 'integer', '_name_': 'id', '_required_': true},
        {
          'type': 'object',
          '_name_': 'user_update',
          '_required_': true,
          'properties': {
            'full_name': {'type': 'string', '_required_': false},
            'locked': {'type': 'boolean', '_required_': true},
          },
        },
      ],
    },
  };

  /// Data protection tasks by service; remove a key to hide that kind.
  final protection = <String, List<Map<String, dynamic>>>{
    'pool.snapshottask': [
      {
        'id': 1,
        'dataset': 'tank/media',
        'recursive': true,
        'lifetime_value': 2,
        'lifetime_unit': 'WEEK',
        'enabled': true,
        'schedule': {
          'minute': '00',
          'hour': '*',
          'dom': '*',
          'month': '*',
          'dow': '*',
          'begin': '00:00',
          'end': '23:59',
        },
        'state': {
          'state': 'FINISHED',
          'datetime': {r'$date': 1760000000000},
        },
      },
    ],
    'replication': [
      {
        'id': 1,
        'name': 'offsite',
        'direction': 'PUSH',
        'source_datasets': ['tank/media'],
        'target_dataset': 'backup/media',
        'enabled': true,
        'state': {
          'state': 'ERROR',
          'datetime': {r'$date': 1760000000000},
          'error': 'No route to host',
        },
        'job': null,
      },
    ],
    'cloudsync': [
      {
        'id': 1,
        'description': 'Photos to B2',
        'direction': 'PUSH',
        'path': '/mnt/tank/photos',
        'credentials': {'id': 1, 'name': 'Backblaze'},
        'enabled': false,
        'job': {
          'id': 5,
          'state': 'RUNNING',
          'progress': {'percent': 42},
        },
      },
    ],
    'cloud_backup': [],
    'rsynctask': [
      {
        'id': 1,
        'desc': 'Mirror to backup box',
        'path': '/mnt/tank/media',
        'user': 'root',
        'mode': 'MODULE',
        'remotehost': 'backup.lan',
        'remotemodule': 'media',
        'remotepath': '',
        'direction': 'PUSH',
        'delete': false,
        'enabled': true,
        'schedule': {
          'minute': '0',
          'hour': '0',
          'dom': '*',
          'month': '*',
          'dow': '0',
        },
        'job': null,
      },
    ],
  };

  final _finishedJobs = <int, Map<String, dynamic>>{};

  /// The one job `core.get_jobs` lists.
  static const runningScrub = {
    'id': 7,
    'method': 'pool.scrub.run',
    'state': 'RUNNING',
    'arguments': ['tank'],
    'progress': {'percent': 40, 'description': 'Scrubbing'},
    'abortable': true,
    'time_started': {r'$date': 1760000000000},
  };
  var _nextJobId = 100;

  /// False leaves [runningScrub] out, for a server with nothing running.
  bool scrubRunning = true;

  /// More jobs for `core.get_jobs` (oldest first, ids above [runningScrub]'s):
  /// tests add and change these to start and finish jobs.
  final jobs = <Map<String, dynamic>>[];

  /// Events passed to `core.subscribe`.
  final subscriptions = <String>[];

  /// What `app.container_log_follow` sends first when subscribed to.
  var appLogLines = <String>[
    '2026-10-25T20:00:01Z INFO server started',
    '2026-10-25T20:00:02Z WARN cache is cold',
    '\x1B[31m2026-10-25T20:00:03Z ERROR disk not found\x1B[0m',
  ];

  /// Whether log events carry the arguments in their collection name
  /// (`app.container_log_follow:{...}`) as well as the plain one.
  var logCollectionWithArgs = false;
  String? _logEvent;

  /// Sends a `collection_update` to every connected API socket.
  void pushEvent(String collection, String msg, Map<String, dynamic> fields) {
    for (final socket in _apiSockets) {
      socket.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'method': 'collection_update',
          'params': {
            'msg': msg,
            'collection': collection,
            'id': fields['id'],
            'fields': fields,
          },
        }),
      );
    }
  }

  /// Sends one more line to everyone following the log.
  void pushLogLine(String line) {
    final event = _logEvent;
    if (event == null) return;
    final collection = logCollectionWithArgs
        ? event
        : 'app.container_log_follow';
    for (final socket in _apiSockets) {
      socket.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'method': 'collection_update',
          'params': {
            'msg': 'added',
            'collection': collection,
            'id': 1,
            'fields': {'data': line},
          },
        }),
      );
    }
  }

  /// Paths of WebSocket connections, e.g. `/api/v25.10.5`.
  final connectedPaths = <String>[];

  /// Answer `core.get_methods` for a service with an error.
  bool failingMethodLookups = false;

  /// Refuse calls other than `auth.*` before login, like the middleware.
  bool requireLogin = false;

  final _apiSockets = <WebSocket>[];

  /// Closes every API connection, as a phone does to a backgrounded app.
  Future<void> dropConnections() async {
    final sockets = [..._apiSockets];
    _apiSockets.clear();
    for (final socket in sockets) {
      await socket.close();
    }
  }

  int get port => _server.port;

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    if (request.uri.path.startsWith('/icons/')) {
      // A 1×1 PNG, standing in for app catalog icons.
      request.response.headers.contentType = ContentType('image', 'png');
      request.response.add(base64Decode(_pixelPng));
      await request.response.close();
      return;
    }
    if (request.uri.path == '/api/versions') {
      if (versions == null) {
        request.response.statusCode = HttpStatus.notFound;
      } else {
        request.response.write(jsonEncode(versions));
      }
      await request.response.close();
      return;
    }
    if (request.uri.path.startsWith('/api/') &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      connectedPaths.add(request.uri.path);
      final socket = await WebSocketTransformer.upgrade(request);
      _apiSockets.add(socket);
      var awaitingOtp = false;
      var signedIn = false;
      void notify(String collection, String msg, Object? fields) => socket.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'method': 'collection_update',
          'params': {
            'msg': msg,
            'collection': collection,
            'id': 1,
            'fields': fields,
          },
        }),
      );
      socket.listen((raw) {
        // A message that was already on its way when the connection was
        // dropped (dropConnections) gets no answer. The state alone does not
        // tell: it stays open for a moment after close(), when the socket can
        // no longer be written to.
        if (!_apiSockets.contains(socket) ||
            socket.readyState != WebSocket.open) {
          return;
        }
        final message = jsonDecode(raw as String) as Map<String, dynamic>;
        final params = message['params'] as List<dynamic>;
        Object? result;
        final method = message['method'] as String;
        calls.add((method, params));
        if (requireLogin && !signedIn && !method.startsWith('auth.login')) {
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': message['id'],
              'error': {
                'code': -32001,
                'message': 'Method call error',
                'data': {
                  'error': 207,
                  'errname': 'ENOTAUTHENTICATED',
                  'reason': 'Not authenticated',
                },
              },
            }),
          );
          return;
        }
        if (method.startsWith('$snapshotService.')) {
          try {
            result = _snapshotCall(method.split('.').last, params);
          } on StateError catch (e) {
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[EFAULT] ${e.message}'},
                },
              }),
            );
            return;
          }
        }
        final dot = method.lastIndexOf('.');
        if (dot > 0 && protection.containsKey(method.substring(0, dot))) {
          result = _protectionCall(
            method.substring(0, dot),
            method.substring(dot + 1),
            params,
          );
        }
        switch (method) {
          case 'auth.login_ex':
            final data = params.first as Map<String, dynamic>;
            final ok =
                data['username'] == username &&
                (data['password'] == password || data['api_key'] == apiKey);
            if (!ok) {
              result = {'response_type': 'AUTH_ERR'};
            } else if (otp != null) {
              awaitingOtp = true;
              result = {'response_type': 'OTP_REQUIRED', 'username': username};
            } else {
              signedIn = true;
              result = _success();
            }
          case 'auth.login_ex_continue':
            final data = params.first as Map<String, dynamic>;
            signedIn = awaitingOtp && data['otp_token'] == otp;
            result = signedIn ? _success() : {'response_type': 'AUTH_ERR'};
          case 'auth.me':
            result = {'pw_name': username};
          case 'system.info':
            result = {'hostname': 'nas', 'version': '25.10.7'};
          case 'core.subscribe'
              when failingRealtime && params.first == 'reporting.realtime':
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[EACCES] Not allowed'},
                },
              }),
            );
            return;
          case 'core.subscribe':
            subscriptions.add(params.first as String);
            result = 'sub-${subscriptions.length}';
          case 'core.unsubscribe':
            result = null;
          case 'core.get_methods' when params.isEmpty:
            result = methodDocs;
          case 'core.get_methods' when failingMethodLookups:
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[EFAULT] Try again'},
                },
              }),
            );
            return;
          case 'core.get_methods':
            final service = params.first as String;
            result = <String, dynamic>{
              if (service == snapshotService)
                for (final m in [
                  'query',
                  'create',
                  'delete',
                  'rollback',
                  if (snapshotClone) 'clone',
                ])
                  '$service.$m': <String, dynamic>{},
              if (service == 'core') 'core.bulk': <String, dynamic>{},
              if (service == 'sharing.smb')
                'sharing.smb.presets': <String, dynamic>{},
              if (service == 'auth' && oneTimePasswords)
                'auth.generate_onetime_password': <String, dynamic>{},
              if (service == 'user' && shellChoices.isNotEmpty)
                'user.shell_choices': <String, dynamic>{},
              if (service == 'vm' && vmEditor)
                for (final m in [
                  'query',
                  'create',
                  'update',
                  'delete',
                  'bootloader_options',
                  if (secureBootFirmware) 'bootloader_ovmf_choices',
                  'random_mac',
                  'resolution_choices',
                  'maximum_supported_vcpus',
                  'cpu_model_choices',
                ])
                  'vm.$m': <String, dynamic>{},
              if (service == 'vm.device' && vmEditor)
                for (final m in [
                  'query',
                  'create',
                  'update',
                  'delete',
                  'nic_attach_choices',
                  'disk_choices',
                  'bind_choices',
                ])
                  'vm.device.$m': <String, dynamic>{},
              if (service == 'app' && catalog)
                for (final m in ['available', 'create', 'update', 'config'])
                  'app.$m': <String, dynamic>{},
              if (service == 'catalog' && catalog)
                for (final m in ['get_app_details', 'sync'])
                  'catalog.$m': <String, dynamic>{},
              if (service == 'docker' && catalog)
                'docker.status': <String, dynamic>{},
              if (service == 'smart.test' && smart)
                for (final m in ['results', 'manual_test'])
                  'smart.test.$m': <String, dynamic>{},
              if (service == 'disk' && smartAttributes)
                'disk.smart_attributes': <String, dynamic>{},
              if (service == 'sharing.s3' && v27)
                for (final m in ['query', 'create', 'update', 'delete'])
                  'sharing.s3.$m': <String, dynamic>{},
              if (service == 'sharing.webshare' && v27)
                for (final m in ['query', 'create', 'update', 'delete'])
                  'sharing.webshare.$m': <String, dynamic>{},
              if (service == 's3.accesskey' && v27)
                for (final m in ['query', 'create', 'update', 'delete'])
                  's3.accesskey.$m': <String, dynamic>{},
              if (service == 's3' && v27) 's3.config': <String, dynamic>{},
              if (service == 'truenas.entitlements' && v27)
                'truenas.entitlements.check': <String, dynamic>{},
              if (service == 'service' && !legacy)
                'service.control': <String, dynamic>{},
              if (service.startsWith('nvmet.') && !legacy)
                for (final m in [
                  'query',
                  if (service == 'nvmet.port') 'transport_address_choices',
                  if (!nvmetReadOnly) ...['create', 'update', 'delete'],
                ])
                  '$service.$m': <String, dynamic>{},
              if (service == 'iscsi.extent')
                'iscsi.extent.disk_choices': <String, dynamic>{},
              if (service == 'container' && !legacy)
                for (final m in [
                  'query',
                  if (containerManagement) ...[
                    'create',
                    'update',
                    'delete',
                    'pool_choices',
                  ],
                ])
                  'container.$m': <String, dynamic>{},
              if (service == 'container.image' &&
                  !legacy &&
                  containerManagement)
                'container.image.query_registry': <String, dynamic>{},
              if (service == 'container.device' &&
                  !legacy &&
                  containerManagement)
                for (final m in [
                  'create',
                  'update',
                  'delete',
                  'nic_attach_choices',
                  'gpu_choices',
                  'usb_choices',
                ])
                  'container.device.$m': <String, dynamic>{},
              if (service == 'lxc' && !legacy)
                'lxc.config': <String, dynamic>{},
              if (service == 'virt.instance' && legacy)
                'virt.instance.query': <String, dynamic>{},
              if (protection.containsKey(service))
                '$service.query': <String, dynamic>{},
              if (service == 'reporting' && reporting)
                for (final m
                    in legacy
                        ? ['netdata_graphs', 'netdata_get_data']
                        : ['graphs', 'get_data'])
                  'reporting.$m': <String, dynamic>{},
              if (service == 'update')
                for (final m
                    in legacy
                        ? ['check_available', 'update']
                        : [
                            'status',
                            'run',
                            'config',
                            if (!updateReadOnly) 'update',
                            'profile_choices',
                          ])
                  'update.$m': <String, dynamic>{},
            };
          case 'reporting.netdata_graphs' || 'reporting.graphs':
            result = [
              for (final g in sampleReportingGraphs)
                if (!hiddenGraphs.contains(g['name'])) g,
            ];
          case 'reporting.netdata_get_data' || 'reporting.get_data':
            final graphs = params.first as List;
            final failing = graphs.firstWhere(
              (g) => failingGraphs.contains((g as Map)['name']),
              orElse: () => null,
            );
            if (failing != null) {
              socket.add(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': message['id'],
                  'error': {
                    'code': -32001,
                    'message': 'Method call error',
                    'data': {'reason': '[EFAULT] No data'},
                  },
                }),
              );
              return;
            }
            result = [
              for (final g in graphs)
                sampleReportingData(
                  (g as Map)['name'] as String,
                  g['identifier'] as String?,
                ),
            ];
          case 'keychaincredential.query':
            result = [
              {'id': 3, 'name': 'backup-box', 'type': 'SSH_CREDENTIALS'},
            ];
          case 'cloudsync.credentials.query':
            result = [
              {
                'id': 1,
                'name': 'Backblaze',
                'provider': {'type': 'B2'},
              },
            ];
          case 'service.query':
            result = services;
          case 'service.control':
            _setServiceState(params[1] as String, params[0] as String);
            result = _job();
          case 'service.start' || 'service.stop' || 'service.restart':
            _setServiceState(params[0] as String, method.split('.').last);
            result = true;
          case 'service.update':
            services.firstWhere((s) => s['id'] == params[0])['enable'] =
                (params[1] as Map)['enable'];
            result = params[0];
          case 'sharing.smb.query':
            result = smbShares;
          case 'sharing.smb.presets':
            // 25.04 answers with its older presets, under other names.
            result = {
              for (final name
                  in legacy
                      ? ['NO_PRESET', 'DEFAULT_SHARE', 'ENHANCED_TIMEMACHINE']
                      : [
                          'DEFAULT_SHARE',
                          'LEGACY_SHARE',
                          'TIMEMACHINE_SHARE',
                          'MULTIPROTOCOL_SHARE',
                          'TIME_LOCKED_SHARE',
                          'EXTERNAL_SHARE',
                        ])
                name: {'verbose_name': name},
            };
          case 'sharing.smb.create':
            final data = params.first as Map<String, dynamic>;
            smbShares.add({
              'id': smbShares.length + 1,
              'enabled': true,
              'browsable': true,
              'locked': false,
              ...data,
            });
            result = smbShares.last;
          case 'sharing.smb.update':
            smbShares
                .firstWhere((s) => s['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = true;
          case 'sharing.smb.delete':
            smbShares.removeWhere((s) => s['id'] == params[0]);
            result = true;
          case 'sharing.nfs.query':
            result = nfsShares;
          case 'sharing.nfs.create':
            final data = params.first as Map<String, dynamic>;
            nfsShares.add({
              'id': nfsShares.length + 1,
              'enabled': true,
              ...data,
            });
            result = nfsShares.last;
          case 'sharing.nfs.update':
            nfsShares
                .firstWhere((s) => s['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = true;
          case 'sharing.nfs.delete':
            nfsShares.removeWhere((s) => s['id'] == params[0]);
            result = true;
          case 'truenas.entitlements.check':
            final licensed = !unlicensed.contains(params.first);
            result = {
              'entitled': licensed,
              'reason': licensed ? 'ENTITLED' : 'NO_LICENSE',
              'message': licensed
                  ? ''
                  : 'This system is not licensed to use the '
                        '${params.first} feature.',
            };
          case 'sharing.webshare.query':
            result = webshares;
          case 'sharing.webshare.create':
            final data = params.first as Map<String, dynamic>;
            webshares.add({
              'id': webshares.length + 1,
              'enabled': true,
              'locked': false,
              ...data,
            });
            result = webshares.last;
          case 'sharing.webshare.update':
            webshares
                .firstWhere((s) => s['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = true;
          case 'sharing.webshare.delete':
            webshares.removeWhere((s) => s['id'] == params[0]);
            result = null;
          case 's3.config':
            result = {'listeners': s3Listeners};
          case 'sharing.s3.query':
            result = s3Buckets;
          case 'sharing.s3.create':
            final data = params.first as Map<String, dynamic>;
            s3Buckets.add({
              'id': s3Buckets.length + 1,
              'layout': 'BUCKET',
              'enabled': true,
              'versioning': 'OFF',
              ...data,
            });
            result = s3Buckets.last;
          case 'sharing.s3.update':
            s3Buckets
                .firstWhere((b) => b['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = true;
          case 'sharing.s3.delete':
            s3Buckets.removeWhere((b) => b['id'] == params[0]);
            result = true;
          case 's3.accesskey.query':
            result = s3Keys;
          case 's3.accesskey.create':
            final data = params.first as Map<String, dynamic>;
            s3Keys.add({
              'id': s3Keys.length + 1,
              'access_key': 'AKIAEXAMPLEKEY000002',
              'enabled': true,
              'status': 'ENABLED',
              ...data,
            });
            result = {...s3Keys.last, 'secret': 'shown-only-once'};
          case 's3.accesskey.update':
            final key = s3Keys.firstWhere((k) => k['id'] == params[0]);
            key.addAll(params[1] as Map<String, dynamic>);
            key['status'] = key['enabled'] == true ? 'ENABLED' : 'DISABLED';
            result = key;
          case 's3.accesskey.delete':
            s3Keys.removeWhere((k) => k['id'] == params[0]);
            result = true;
          case 'app.container_console_choices':
            result = {
              'c0ffee': {
                'service_name': 'jellyfin',
                'image': 'jellyfin/jellyfin:10.10.7',
                'state': 'running',
                'id': 'c0ffee',
              },
            };
          case 'app.query':
            result = apps;
          case 'app.start' || 'app.stop' || 'app.redeploy' || 'app.upgrade':
            final app = apps.firstWhere((a) => a['name'] == params[0]);
            if (method == 'app.upgrade' &&
                failingUpgrades.contains(params[0])) {
              socket.add(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': message['id'],
                  'error': {
                    'code': -32001,
                    'message': 'Method call error',
                    'data': {'reason': '[EFAULT] Upgrade failed'},
                  },
                }),
              );
              return;
            }
            app['state'] = method == 'app.stop' ? 'STOPPED' : 'RUNNING';
            if (method == 'app.upgrade') {
              app['human_version'] = app['latest_version'];
              app['upgrade_available'] = false;
            }
            result = _job();
          case 'core.bulk':
            result = _bulk(params[0] as String, params[1] as List<dynamic>);
          case 'app.delete':
            apps.removeWhere((a) => a['name'] == params[0]);
            result = _job();
          case 'app.available':
            result = catalogApps;
          case 'catalog.get_app_details':
            result = catalogDetails[params[0]] ?? {};
          case 'catalog.sync':
            catalogSyncs++;
            result = _job();
          case 'docker.status':
            result = {'status': dockerStatus, 'description': dockerStatus};
          case 'app.config':
            result = appConfigs[params[0]] ?? {};
          case 'app.create':
            final data = params.first as Map<String, dynamic>;
            appCreates.add(data);
            if (appJobState != 'FAILED') {
              final name = data['app_name'] as String;
              apps.add({
                'name': name,
                'id': name,
                'state': 'DEPLOYING',
                'human_version': data['version'] ?? '',
                'version': data['version'] ?? '',
                'upgrade_available': false,
                'image_updates_available': false,
                'custom_app': data['custom_app'] == true,
                'metadata': {
                  'title': name,
                  'name': data['catalog_app'],
                  'train': data['train'],
                },
                'active_workloads': {'containers': 0, 'images': []},
                'portals': {},
              });
              appConfigs[name] = data['values'] as Map<String, dynamic>? ?? {};
            }
            result = _appJob();
          case 'app.update':
            final data = params[1] as Map<String, dynamic>;
            appUpdates.add((params[0] as String, data));
            if (appJobState != 'FAILED') {
              appConfigs[params[0] as String] =
                  (data['values'] ?? data['custom_compose_config'])
                      as Map<String, dynamic>;
            }
            result = _appJob();
          case 'vm.query':
            final filter = params.isEmpty ? null : params[0] as List<dynamic>;
            result = filter == null || filter.isEmpty
                ? vms
                : [
                    for (final v in vms)
                      if (v['id'] == (filter.first as List<dynamic>)[2]) v,
                  ];
          case 'vm.create':
            {
              // Like 25.04: the kind of a device sits inside its attributes.
              final raw =
                  ((params[0] as Map)['devices'] as List<dynamic>? ?? []);
              if (raw.any(
                (d) =>
                    d is! Map ||
                    d.containsKey('dtype') ||
                    (d['attributes'] as Map?)?['dtype'] == null,
              )) {
                socket.add(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': message['id'],
                    'error': {
                      'code': -32001,
                      'message': 'Method call error',
                      'data': {'reason': '[EINVAL] attributes.dtype: Required'},
                    },
                  }),
                );
                return;
              }
            }
            final data = {...params[0] as Map<String, dynamic>};
            final id =
                vms.fold<int>(
                  0,
                  (m, v) => (v['id'] as int) > m ? v['id'] as int : m,
                ) +
                1;
            final devices = data.remove('devices') as List<dynamic>? ?? [];
            vms.add({
              'id': id,
              ...data,
              'status': {'state': 'STOPPED', 'pid': null},
            });
            for (final d in devices) {
              vmDevices.add({
                'id': 100 + vmDevices.length,
                'vm': id,
                'order': 1000 + vmDevices.length,
                ...(d as Map<String, dynamic>),
              });
            }
            result = vms.last;
          case 'vm.update':
            vms
                .firstWhere((v) => v['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = vms.firstWhere((v) => v['id'] == params[0]);
          case 'vm.delete':
            vms.removeWhere((v) => v['id'] == params[0]);
            vmDevices.removeWhere((d) => d['vm'] == params[0]);
            result = true;
          case 'vm.bootloader_options':
            result = {'UEFI': 'UEFI', 'UEFI_CSM': 'Legacy BIOS'};
          case 'vm.bootloader_ovmf_choices':
            result = {
              for (final f in [
                'OVMF_CODE.fd',
                'OVMF_CODE.secboot.fd',
                'OVMF_CODE_4M.fd',
                'OVMF_CODE_4M.secboot.fd',
              ])
                f: f,
            };
          case 'vm.cpu_model_choices':
            result = {'Skylake-Client': 'Skylake-Client'};
          case 'vm.resolution_choices':
            result = {'1024x768': '1024x768', '1920x1080': '1920x1080'};
          case 'vm.maximum_supported_vcpus':
            result = 16;
          case 'vm.random_mac':
            result = '00:a0:98:aa:bb:cc';
          case 'vm.device.query':
            final vmId = ((params[0] as List).first as List)[2];
            result = [
              for (final d in vmDevices)
                if (d['vm'] == vmId) d,
            ];
          case 'vm.device.create':
            final data = params[0] as Map<String, dynamic>;
            {
              // Like 25.04: the kind of a device sits inside its attributes.
              final raw = [params[0]];
              if (raw.any(
                (d) =>
                    d is! Map ||
                    d.containsKey('dtype') ||
                    (d['attributes'] as Map?)?['dtype'] == null,
              )) {
                socket.add(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': message['id'],
                    'error': {
                      'code': -32001,
                      'message': 'Method call error',
                      'data': {'reason': '[EINVAL] attributes.dtype: Required'},
                    },
                  }),
                );
                return;
              }
            }
            vmDevices.add({
              'id': 100 + vmDevices.length,
              'order': 1000 + vmDevices.length,
              ...data,
            });
            result = vmDevices.last;
          case 'vm.device.update':
            vmDevices
                .firstWhere((d) => d['id'] == params[0])
                .addAll(params[1] as Map<String, dynamic>);
            result = vmDevices.firstWhere((d) => d['id'] == params[0]);
          case 'vm.device.delete':
            vmDevices.removeWhere((d) => d['id'] == params[0]);
            result = true;
          case 'vm.device.nic_attach_choices':
            result = v27
                ? {
                    'BRIDGE': ['br0'],
                    'MACVLAN': ['enp1s0'],
                  }
                : {'enp1s0': 'enp1s0', 'br0': 'br0'};
          case 'vm.device.disk_choices':
            result = diskChoices;
          case 'vm.device.bind_choices':
            result = {'0.0.0.0': '0.0.0.0'};
          case 'vm.start' || 'vm.poweroff':
            (vms.firstWhere((v) => v['id'] == params[0])['status']
                as Map)['state'] = method == 'vm.start'
                ? 'RUNNING'
                : 'STOPPED';
            result = method == 'vm.start' ? null : true;
          case 'vm.stop' || 'vm.restart':
            (vms.firstWhere((v) => v['id'] == params[0])['status']
                as Map)['state'] = method == 'vm.stop'
                ? 'STOPPED'
                : 'RUNNING';
            result = _job();
          case 'container.query' || 'virt.instance.query':
            final filters = params.isEmpty ? const [] : params[0] as List;
            result = [
              for (final c in containers)
                if (filters.isEmpty || c['id'] == (filters.first as List)[2]) c,
            ];
          case 'container.start':
            (_container(params[0])['status'] as Map)['state'] = 'RUNNING';
            result = null;
          case 'container.stop':
            (_container(params[0])['status'] as Map)['state'] = 'STOPPED';
            result = _job();
          case 'container.pool_choices':
            result = {'fast': 'fast', 'tank': 'tank'};
          case 'lxc.config':
            result = {'preferred_pool': 'tank', 'bridge': null};
          case 'container.image.query_registry':
            result = containerImages;
          case 'container.create':
            result = _createContainer(params[0] as Map<String, dynamic>);
          case 'container.update':
            _container(params[0]).addAll(params[1] as Map<String, dynamic>);
            result = _container(params[0]);
          case 'container.delete':
            final options = params[1] as Map<String, dynamic>;
            final row = _container(params[0]);
            final refusal =
                (row['status'] as Map)['state'] != 'STOPPED' &&
                    options['force'] != true
                ? 'Stop it first'
                : containerHasSnapshots && options['recursive'] != true
                ? 'Set `recursive` to delete the container'
                : null;
            final job = _job();
            if (refusal == null) {
              containers.remove(row);
            } else {
              _finishedJobs[job] = {
                'id': job,
                'state': 'FAILED',
                'error': refusal,
              };
            }
            result = job;
          case 'container.device.create':
            final data = params[0] as Map<String, dynamic>;
            final devices = _devicesOf(_container(data['container']));
            devices.add({'id': 30 + devices.length, ...data});
            result = devices.last;
          case 'container.device.update':
            final device = containers
                .expand(_devicesOf)
                .firstWhere((d) => d['id'] == params[0]);
            // The server merges the attributes it is sent.
            device['attributes'] = {
              ...device['attributes'] as Map<String, dynamic>,
              ...(params[1] as Map)['attributes'] as Map<String, dynamic>,
            };
            result = device;
          case 'container.device.delete':
            for (final c in containers) {
              _devicesOf(c).removeWhere((d) => d['id'] == params[0]);
            }
            result = true;
          case 'container.device.nic_attach_choices':
            result = {
              'BRIDGE': ['truenasbr0'],
              'MACVLAN': ['enp1s0'],
            };
          case 'container.device.gpu_choices':
            result = {'0000:01:00.0': 'NVIDIA'};
          case 'container.device.usb_choices':
            result = {
              'usb_1_2': {'available': true, 'description': 'Zigbee stick'},
              'usb_1_3': {'available': false, 'description': 'In use'},
            };
          case 'virt.instance.start' ||
              'virt.instance.stop' ||
              'virt.instance.restart':
            containers.single['status'] = method.endsWith('stop')
                ? 'STOPPED'
                : 'RUNNING';
            result = _job();
          case 'iscsi.target.query':
            result = [
              {'id': 1, 'name': 'vm', 'alias': 'VM disks', 'mode': 'ISCSI'},
            ];
          case 'iscsi.extent.query':
            result = [
              {
                'id': 1,
                'name': 'vm-disk',
                'type': 'DISK',
                'disk': 'zvol/tank/vm',
                'enabled': true,
                'ro': false,
              },
            ];
          case 'iscsi.extent.disk_choices':
            final used = [
              for (final n in nvmet['namespace']!) n['device_path'],
            ];
            result = {
              if (!used.contains('zvol/tank/vm'))
                'zvol/tank/vm': 'tank/vm (10 GiB)',
            };
          case _
              when nvmetRejection != null &&
                  method.startsWith('nvmet.') &&
                  method.endsWith('.create'):
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': nvmetRejection},
                },
              }),
            );
            return;
          case _ when method.startsWith('nvmet.'):
            result = _nvmet(method, params);
          case 'user.query':
            final hideBuiltin = (params.first as List).length > 1;
            result = [
              for (final u in users)
                if (!hideBuiltin || u['builtin'] != true) u,
            ];
          case 'user.create':
            final data = params.first as Map<String, dynamic>;
            users.add({
              'id': 71,
              'uid': 3001,
              'username': data['username'],
              'full_name': data['full_name'],
              'builtin': false,
              'locked': false,
              'smb': data['smb'],
              'local': true,
            });
            result = 71;
          case 'user.update':
            users
                .firstWhere((u) => u['id'] == params.first)
                .addAll(params[1] as Map<String, dynamic>);
            result = params.first;
          case 'user.shell_choices':
            result = shellChoices;
          case 'auth.generate_onetime_password':
            result = '1_abcdef-ghijkl-mnopqr-stuvwx';
          case 'user.delete':
            users.removeWhere((u) => u['id'] == params.first);
            result = true;
          case 'group.query':
            // 25.04 orders in the database, where the column is `group`.
            final options = params.length > 1 ? asMapOrEmpty(params[1]) : {};
            if (legacy && '${options['order_by']}'.contains('name')) {
              socket.add(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': message['id'],
                  'error': {
                    'code': -32001,
                    'message': 'Method call error',
                    'data': {'reason': "'name'"},
                  },
                }),
              );
              return;
            }
            result = groups;
          case 'group.create':
            groups.add({
              'id': 41,
              'gid': 3001,
              'name': (params.first as Map)['name'],
              'builtin': false,
              'users': [],
              'local': true,
            });
            result = 41;
          case 'group.update':
            final changes = params[1] as Map<String, dynamic>;
            final group = groups.firstWhere((g) => g['id'] == params.first);
            if (changes['name'] != null) group['name'] = changes['name'];
            if (changes['users'] != null) group['users'] = changes['users'];
            result = params.first;
          case 'group.delete':
            groups.removeWhere((g) => g['id'] == params.first);
            result = true;
          case 'api_key.query':
            result = apiKeys;
          case 'api_key.create':
            final data = params.first as Map<String, dynamic>;
            apiKeys.add({
              'id': 2,
              'name': data['name'],
              'username': data['username'],
              'revoked': false,
            });
            result = {'id': 2, 'name': data['name'], 'key': '2-SECRETKEY'};
          case 'api_key.delete':
            apiKeys.removeWhere((k) => k['id'] == params.first);
            result = true;
          case 'network.general.summary':
            result = {
              'ips': {
                'enp1s0': {
                  'IPV4': ['192.168.1.10/24'],
                  'IPV6': ['fe80::1/64'],
                },
              },
              'default_routes': ['192.168.1.1'],
              'nameservers': ['1.1.1.1', '9.9.9.9'],
            };
          case 'network.configuration.config':
            result = {'hostname': 'nas', 'domain': 'local'};
          case 'interface.query':
            result = [
              {
                'id': 'enp1s0',
                'name': 'enp1s0',
                'type': 'PHYSICAL',
                'description': 'Onboard',
                'ipv4_dhcp': true,
                'state': {
                  'link_state': 'LINK_STATE_UP',
                  'mtu': 1500,
                  'link_address': '00:11:22:33:44:55',
                  'hardware_link_address': '00:11:22:33:44:55',
                },
              },
              {
                'id': 'enp2s0',
                'name': 'enp2s0',
                'type': 'PHYSICAL',
                'description': '',
                'ipv4_dhcp': false,
                'state': {
                  'link_state': 'LINK_STATE_DOWN',
                  'mtu': 1500,
                  'link_address': 'aa:bb:cc:dd:ee:02',
                },
              },
            ];
          case 'certificate.query':
            result = [
              {
                'id': 1,
                'name': 'truenas_default',
                'common': 'localhost',
                'san': ['DNS:localhost'],
                'until': 'Tue Oct 13 08:00:00 2026',
                'expired': false,
              },
              {
                'id': 2,
                'name': 'old',
                'common': 'nas.example.com',
                'san': [],
                'until': 'Mon Jan  1 00:00:00 2024',
                'expired': true,
              },
            ];
          case 'update.status':
            result = {
              'code': rebootRequired ? 'REBOOT_REQUIRED' : 'NORMAL',
              'error': null,
              'status': {
                'current_version': {'version': '25.10.7'},
                'new_version': availableUpdate == null
                    ? null
                    : {
                        'version': availableUpdate,
                        'release_notes_url': 'https://example.com/notes',
                        'filesize': 1073741824,
                        'changelog': 'Fixes for SMB and apps.',
                      },
              },
            };
          case 'update.check_available':
            result = rebootRequired
                ? {'status': 'REBOOT_REQUIRED'}
                : availableUpdate == null
                ? {'status': 'UNAVAILABLE'}
                : {'status': 'AVAILABLE', 'version': availableUpdate};
          case 'update.update' when !legacy:
            updateProfile = (params.first as Map)['profile'] as String;
            result = {'id': 1, 'autocheck': true, 'profile': updateProfile};
          case 'update.run' || 'update.update':
            result = _job();
          case 'update.config':
            result = {'id': 1, 'autocheck': true, 'profile': updateProfile};
          case 'update.profile_choices' when failingProfileChoices:
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[ENETUNREACH] Offline'},
                },
              }),
            );
            return;
          case 'update.profile_choices':
            result = {
              for (final (id, name, available) in [
                ('DEVELOPER', 'Developer', false),
                ('EARLY_ADOPTER', 'Early Adopter', true),
                ('GENERAL', 'General', true),
              ])
                id: {
                  'name': name,
                  'footnote': '',
                  'description': '$name releases.',
                  'available': available,
                },
            };
          case 'boot.environment.query':
            result = bootEnvironments;
          case 'boot.environment.activate':
            final id = (params.first as Map)['id'];
            for (final env in bootEnvironments) {
              env['activated'] = env['id'] == id;
            }
            result = true;
          case 'boot.environment.keep':
            final data = params.first as Map;
            bootEnvironments.firstWhere((e) => e['id'] == data['id'])['keep'] =
                data['value'];
            result = true;
          case 'boot.environment.destroy':
            final id = (params.first as Map)['id'];
            bootEnvironments.removeWhere((e) => e['id'] == id);
            result = null;
          case 'system.reboot' || 'system.shutdown':
            result = _job();
          case 'auth.generate_token':
            shellTokenParams = params;
            result = shellToken;
          case 'core.resize_shell':
            shellResizes.add(params);
          case 'test.fail':
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[EINVAL] test.fail.name: Bad name'},
                },
              }),
            );
            return;
          case 'test.job':
            result = _job();
          case 'pool.query' when failingPools:
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': message['id'],
                'error': {
                  'code': -32001,
                  'message': 'Method call error',
                  'data': {'reason': '[EFAULT] Pool query failed'},
                },
              }),
            );
            return;
          case 'pool.query':
            result = pools;
          case 'pool.scrub.scrub':
            result = 12;
          case 'pool.dataset.query':
            result = datasets;
          case 'pool.dataset.create':
            final data = params.first as Map<String, dynamic>;
            datasets.add(
              _dataset(
                data['name'] as String,
                0,
                3000,
                volume: data['type'] == 'VOLUME',
              ),
            );
            result = datasets.last;
          case 'pool.dataset.delete':
            final id = params.first as String;
            datasets.removeWhere(
              (d) => d['id'] == id || (d['id'] as String).startsWith('$id/'),
            );
            result = true;
          case 'disk.query':
            result = [
              {
                'name': 'sda',
                'identifier': '{serial}S1',
                'togglesmart': true,
                'size': 4000000000000,
                'type': 'HDD',
                'serial': 'S1',
                'model': 'WD Red',
                'pool': 'tank',
                'rotationrate': 5400,
              },
              {
                'name': 'nvme0n1',
                'size': 500000000000,
                'type': 'SSD',
                'serial': 'S2',
                'model': 'Samsung 980',
                'pool': null,
              },
            ];
          case 'smart.test.results':
            final disk = ((params.first as List).first as List)[2];
            result = [
              if (disk == 'sda')
                {
                  'disk': 'sda',
                  'tests': smartTests,
                  'current_test': smartProgress == null
                      ? null
                      : {'progress': smartProgress},
                },
            ];
          case 'smart.test.manual_test':
            final test = (params.first as List).first as Map<String, dynamic>;
            result = [
              {
                'disk': test['identifier'],
                'identifier': test['identifier'],
                'error': smartRejection,
                'expected_result_time': null,
                'job': null,
              },
            ];
          case 'disk.smart_attributes':
            result = params.first == 'sda' ? smartAttributeRows : [];
          case 'disk.temperatures':
            result = temperatures;
          case 'alert.list':
            result = alerts;
          case 'alert.list_categories':
            result = alertCategories;
          case 'alert.dismiss' || 'alert.restore':
            final alert = alerts.firstWhere((a) => a['uuid'] == params.first);
            alert['dismissed'] = message['method'] == 'alert.dismiss';
          case 'core.get_jobs'
              when params.isNotEmpty &&
                  (params.first as List).isNotEmpty &&
                  ((params.first as List).first as List)[0] == 'method' &&
                  ((params.first as List).first as List)[1] == 'nin':
            // The history list without the hidden job types.
            final hidden = ((params.first as List).first as List)[2] as List;
            final limit = params.length > 1
                ? (params[1] as Map)['limit'] as int?
                : null;
            result = [
              for (final job in [
                ...jobs.reversed,
                if (scrubRunning) runningScrub,
              ])
                if (!hidden.contains(job['method'])) job,
            ].take(limit ?? 1000).toList();
          case 'core.get_jobs'
              when params.isNotEmpty &&
                  (params.first as List).isNotEmpty &&
                  ((params.first as List).first as List)[0] == 'id' &&
                  (((params.first as List).first as List)[1] == '>' ||
                      ((params.first as List).first as List)[1] == 'in'):
            final filter = (params.first as List).first as List;
            result = [
              for (final job in jobs)
                if (filter[1] == '>'
                    ? (job['id'] as int) > (filter[2] as int)
                    : (filter[2] as List).contains(job['id']))
                  job,
            ];
          case 'core.get_jobs'
              when params.isNotEmpty &&
                  (params.first as List).isNotEmpty &&
                  ((params.first as List).first as List)[0] == 'state':
            // The jobs that are waiting or running.
            result = [
              if (scrubRunning) runningScrub,
              for (final job in jobs)
                if (job['state'] == 'WAITING' || job['state'] == 'RUNNING') job,
            ];
          case 'core.get_jobs'
              when params.isNotEmpty && (params.first as List).isNotEmpty:
            final filters = params.first as List;
            result = [
              for (final job in _finishedJobs.values.toList().reversed)
                if (filters.every((f) => job[(f as List)[0]] == f[2])) job,
            ];
          case 'core.get_jobs':
            // Newest first, as `order_by: ['-id']` says.
            final limit = params.length > 1
                ? (params[1] as Map)['limit'] as int?
                : null;
            result = [
              ...jobs.reversed,
              if (scrubRunning) runningScrub,
            ].take(limit ?? 1000).toList();
        }
        socket.add(
          jsonEncode({'jsonrpc': '2.0', 'id': message['id'], 'result': result}),
        );
        if (message['method'] == 'core.subscribe' &&
            (params.first as String).startsWith('app.container_log_follow:')) {
          _logEvent = params.first as String;
          appLogLines.forEach(pushLogLine);
        }
        if (message['method'] == 'core.subscribe' &&
            params.first == 'reporting.realtime') {
          notify('reporting.realtime', 'added', sampleRealtimeStats);
        }
        if (message['method'] == 'alert.dismiss' ||
            message['method'] == 'alert.restore') {
          notify('alert.list', 'changed', {'uuid': params.first});
        }
      });
      return;
    }
    if (request.uri.path == '/websocket/shell/' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      var connected = false;
      socket.listen((raw) {
        if (!connected) {
          final message = jsonDecode(raw as String) as Map<String, dynamic>;
          shellOptions = message['options'] as Map<String, dynamic>?;
          shellAttempts.add({...?shellOptions});
          if (shellDenied || message['token'] != shellToken) {
            socket.add(
              jsonEncode({
                'msg': 'failed',
                'error': {'error': 14, 'reason': 'Invalid token'},
              }),
            );
            return;
          }
          connected = true;
          socket.add(jsonEncode({'msg': 'connected', 'id': 'shell-1'}));
          final command = shellOptions?['command'] ?? '/bin/bash';
          if (missingShells.contains(command)) {
            socket.add(
              utf8.encode(
                'OCI runtime exec failed: exec failed: unable to start '
                'container process: exec: "$command": stat $command: no such '
                'file or directory: unknown\r\n',
              ),
            );
            socket.close();
            return;
          }
          socket.add(utf8.encode('truenas# '));
          return;
        }
        final input = utf8.decode(raw as List<int>);
        shellInput.write(input);
        socket.add(utf8.encode('you typed: $input'));
        if (input.contains('exit')) socket.close();
      });
      return;
    }
    request.response.statusCode = HttpStatus.notFound;
    await request.response.close();
  }

  Object? _protectionCall(String service, String verb, List<dynamic> params) {
    final tasks = protection[service]!;
    switch (verb) {
      case 'query':
        return tasks;
      case 'update':
        tasks
            .firstWhere((t) => t['id'] == params.first)
            .addAll(params[1] as Map<String, dynamic>);
        return true;
      case 'delete':
        tasks.removeWhere((t) => t['id'] == params.first);
        return true;
      case 'create':
        tasks.add({
          'id': 99,
          ...params.first as Map<String, dynamic>,
          'state': {'state': 'PENDING'},
        });
        return 99;
      case 'run' || 'sync':
        return service == 'pool.snapshottask' ? null : _job();
      case 'abort':
        return true;
    }
    return null;
  }

  /// Runs [method] over [calls] as one job, as `core.bulk` does, and
  /// returns its id. See [holdBulk].
  int _bulk(String method, List<dynamic> calls) {
    bulkCalls.add((method, calls));
    final id = _nextJobId++;
    final job = <String, dynamic>{
      'id': id,
      'method': 'core.bulk',
      'arguments': [method, calls],
      'state': 'RUNNING',
      'progress': {'percent': 0, 'description': ''},
      'result': null,
    };
    _finishedJobs[id] = job;
    if (holdBulk) {
      _heldBulk.add(id);
    } else {
      _runBulk(job);
    }
    return id;
  }

  void _runBulk(Map<String, dynamic> job) {
    final method = (job['arguments'] as List)[0] as String;
    final calls = (job['arguments'] as List)[1] as List;
    job['result'] = [
      for (final call in calls)
        _applyToApp(method, (call as List).first as String)
            ? {'result': true, 'error': null}
            : {'result': null, 'error': '[EFAULT] Upgrade failed'},
    ];
    job['state'] = 'SUCCESS';
    job['progress'] = {'percent': 100, 'description': ''};
  }

  bool _applyToApp(String method, String name) {
    if (method == 'app.upgrade' && failingUpgrades.contains(name)) return false;
    final app = apps.firstWhere((a) => a['name'] == name);
    app['state'] = method == 'app.stop' ? 'STOPPED' : 'RUNNING';
    if (method == 'app.upgrade') {
      app['human_version'] = app['latest_version'];
      app['upgrade_available'] = false;
    }
    return true;
  }

  final _heldBulk = <int>[];

  /// Finishes the `core.bulk` jobs held by [holdBulk].
  void finishBulk() {
    for (final id in _heldBulk) {
      _runBulk(_finishedJobs[id]!);
    }
    _heldBulk.clear();
  }

  /// The job of `app.create` and `app.update`, as [appJobState] says.
  int _appJob() {
    final id = _nextJobId++;
    _finishedJobs[id] = {
      'id': id,
      'state': appJobState,
      'result': null,
      if (appJobState == 'FAILED') 'error': '[EINVAL] values.network: Invalid',
    };
    return id;
  }

  /// Records a finished job and returns its id.
  int _job() {
    final id = _nextJobId++;
    _finishedJobs[id] = {'id': id, 'state': 'SUCCESS', 'result': true};
    return id;
  }

  void _setServiceState(String service, String verb) {
    services.firstWhere((s) => s['service'] == service)['state'] =
        verb.toUpperCase() == 'STOP' ? 'STOPPED' : 'RUNNING';
  }

  Object? _snapshotCall(String method, List<dynamic> params) {
    switch (method) {
      case 'query':
        if (!v27) return snapshots;
        final options = params.length > 1 ? params[1] as Map : const {};
        final names =
            (options['extra'] as Map?)?['properties'] as List? ?? const [];
        return [
          for (final s in snapshots)
            {
              ...s,
              'properties': {
                for (final name in names)
                  name: name == 'creation'
                      ? {'parsed': _created(s) ~/ 1000}
                      : (s['properties'] as Map)[name],
              },
            },
        ];
      case 'create':
        final data = params.first as Map<String, dynamic>;
        snapshots.add(
          _snapshot('${data['dataset']}@${data['name']}', 1760200000000),
        );
        return snapshots.last;
      case 'delete':
        snapshots.removeWhere((s) => s['id'] == params.first);
        return true;
      case 'rollback':
        final id = params.first as String;
        final options = params[1] as Map<String, dynamic>;
        final target = snapshots.firstWhere((s) => s['id'] == id);
        final newer = snapshots
            .where((s) => _created(s) > _created(target))
            .toList();
        if (newer.isNotEmpty && options['recursive'] != true) {
          throw StateError('more recent snapshots exist');
        }
        snapshots.removeWhere(newer.contains);
        return true;
      case 'clone':
        final data = params.first as Map<String, dynamic>;
        datasets.add(_dataset(data['dataset_dst'] as String, 0, 3000));
        return true;
    }
    return null;
  }

  Map<String, Object?> _success() => {
    'response_type': 'SUCCESS',
    'authenticator': 'LEVEL_1',
    'user_info': {'pw_name': username},
  };
}

Map<String, dynamic> _dataset(
  String id,
  int used,
  int available, {
  bool volume = false,
}) => {
  'id': id,
  'name': id,
  'pool': id.split('/').first,
  'type': volume ? 'VOLUME' : 'FILESYSTEM',
  'encrypted': false,
  'locked': false,
  'mountpoint': volume ? null : '/mnt/$id',
  'used': {'parsed': used, 'value': '$used'},
  'available': {'parsed': available, 'value': '$available'},
  'compression': {'parsed': 'lz4', 'value': 'LZ4'},
  'compressratio': {'parsed': '1.50', 'value': '1.50x'},
  if (volume) 'volsize': {'parsed': 1073741824, 'value': '1G'},
};

int _created(Map<String, dynamic> snapshot) =>
    (snapshot['properties']['creation']['parsed'][r'$date'] as int);

Map<String, dynamic> _snapshot(String id, int created) => {
  'id': id,
  'name': id,
  'dataset': id.split('@').first,
  'snapshot_name': id.split('@').last,
  'properties': {
    'used': {'parsed': 1024},
    'referenced': {'parsed': 4096},
    'creation': {
      'parsed': {r'$date': created},
    },
  },
};

/// A `pool.query` entry with topology and a finished scrub.
const samplePool = {
  'id': 1,
  'name': 'tank',
  'status': 'ONLINE',
  'healthy': true,
  'size': 4000,
  'allocated': 1000,
  'free': 3000,
  'status_detail': null,
  'scan': {
    'function': 'SCRUB',
    'state': 'FINISHED',
    'percentage': 100.0,
    'errors': 0,
    'pause': null,
    'end_time': {r'$date': 1760000000000},
  },
  'topology': {
    'data': [
      {
        'name': 'mirror-0',
        'type': 'MIRROR',
        'status': 'ONLINE',
        'stats': {'read_errors': 0, 'write_errors': 0, 'checksum_errors': 0},
        'children': [
          {
            'name': 'sda1',
            'type': 'DISK',
            'status': 'ONLINE',
            'disk': 'sda',
            'stats': {
              'read_errors': 0,
              'write_errors': 0,
              'checksum_errors': 0,
            },
            'children': [],
          },
          {
            'name': 'sdb1',
            'type': 'DISK',
            'status': 'DEGRADED',
            'disk': 'sdb',
            'stats': {
              'read_errors': 2,
              'write_errors': 0,
              'checksum_errors': 1,
            },
            'children': [],
          },
        ],
      },
    ],
    'log': [],
    'cache': [],
    'spare': [],
    'special': [],
    'dedup': [],
  },
};

/// A security context for the fixture certificate in `test/fixtures`.
SecurityContext testTlsContext() => SecurityContext()
  ..useCertificateChain('test/fixtures/test_cert.pem')
  ..usePrivateKey('test/fixtures/test_key.pem');

/// SHA-256 fingerprint of `test/fixtures/test_cert.pem`.
const testCertFingerprint =
    'CD:BC:91:D1:63:87:24:89:47:17:6C:6E:32:A3:1B:7E:'
    '7C:DF:18:44:9D:35:4C:BC:49:91:6A:06:1E:DA:6C:F6';

/// What `reporting.netdata_graphs` lists.
const sampleReportingGraphs = <Map<String, dynamic>>[
  {
    'name': 'cpu',
    'title': 'CPU Usage',
    'vertical_label': '%CPU',
    'identifiers': <String>[],
  },
  {
    'name': 'cputemp',
    'title': 'CPU Temperature',
    'vertical_label': 'Celsius',
    'identifiers': <String>[],
  },
  {
    'name': 'interface',
    'title': 'Network Traffic',
    'vertical_label': 'Kilobits/s',
    'identifiers': ['eno1', 'eno2'],
  },
  {
    'name': 'arcsize',
    'title': 'ARC Size',
    'vertical_label': 'Mebibytes',
    'identifiers': <String>[],
  },
  {
    'name': 'disktemp',
    'title': 'Disk Temperature',
    'vertical_label': 'Celsius',
    'identifiers': ['sda', 'sdb'],
  },
];

/// First sample of [sampleReportingData], seconds since the epoch.
const sampleReportingStart = 1700000000;

/// Five samples a minute apart, shaped like `reporting.netdata_get_data`.
/// `eno1` carries traffic (in kilobits per second) and `eno2` none; `sdb` is
/// the hotter disk.
Map<String, dynamic> sampleReportingData(String name, String? identifier) {
  List<List<num>> rows(List<num> Function(int i) row) => [
    for (var i = 0; i < 5; i++) [sampleReportingStart + i * 60, ...row(i)],
  ];
  final (legend, data) = switch (name) {
    'cpu' => (
      ['cpu', 'cpu0', 'cpu1'],
      rows((i) => [15.0 + i, 30.0 + i, 40.0 + i]),
    ),
    'cputemp' => (['cpu0', 'cpu1'], rows((i) => [40.0 + i, 42.0 + i])),
    'interface' => (
      ['received', 'sent'],
      rows(
        (i) => identifier == 'eno1' ? [1000.0 * (i + 1), -100.0] : [0.0, 0.0],
      ),
    ),
    'arcsize' => (['arc_size'], rows((i) => [4096.0 + i])),
    'disktemp' => (
      ['temperature_value'],
      rows((i) => [(identifier == 'sdb' ? 41.0 : 35.0) + i]),
    ),
    _ => (<String>[], <List<num>>[]),
  };
  return {
    'name': name,
    'identifier': identifier,
    'legend': ['time', ...legend],
    'data': data,
  };
}

/// A `reporting.realtime` sample as TrueNAS 25.04 to 27 send it.
const sampleRealtimeStats = {
  'cpu': {
    'cpu': {'usage': 23.5, 'temp': 41.0},
    'cpu0': {'usage': 20.0, 'temp': null},
  },
  'memory': {
    'arc_size': 8 * 1024 * 1024 * 1024,
    'arc_free_memory': 0,
    'arc_available_memory': 0,
    'physical_memory_total': 32 * 1024 * 1024 * 1024,
    'physical_memory_available': 20 * 1024 * 1024 * 1024,
  },
  'interfaces': {
    'eno1': {
      'link_state': 'LINK_STATE_UP',
      'speed': 1000,
      'received_bytes_rate': 125000,
      'sent_bytes_rate': 25000,
    },
    'eno2': {
      'link_state': 'LINK_STATE_DOWN',
      'speed': 0,
      'received_bytes_rate': 0,
      'sent_bytes_rate': 0,
    },
  },
  'disks': {},
  'zfs': {},
  'pools': {},
};

Map<String, dynamic> asMapOrEmpty(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

const _pixelPng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
