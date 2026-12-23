import '../models/json.dart';
import '../models/system.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

/// Accounts, API keys, network, certificates, updates, boot environments
/// and power.
class SystemApi {
  SystemApi(this._client, this._catalog);

  final JsonRpcClient _client;
  final MethodCatalog _catalog;

  /// Recorded in the server's audit log for reboots and shutdowns.
  static const powerReason = 'Requested from TrueNAS Mobile';

  Future<List<Map<String, dynamic>>> _query(
    String method, [
    List<Object?> params = const [],
  ]) async => [
    for (final e in await _client.call(method, params) as List<dynamic>)
      asMap(e),
  ];

  // Users and groups

  /// Local users; built-in system accounts only when [builtin] is set.
  Future<List<LocalUser>> users({bool builtin = false}) async =>
      (await _query('user.query', [
        [
          ['local', '=', true],
          if (!builtin) ['builtin', '=', false],
        ],
        {
          'order_by': ['username'],
        },
      ])).map(LocalUser.fromJson).toList();

  /// Creates a user with a matching primary group.
  Future<void> createUser({
    required String username,
    required String fullName,
    required String password,
    bool smb = true,
  }) => _client.call('user.create', [
    {
      'username': username,
      // The server refuses an empty one.
      'full_name': fullName.isEmpty ? username : fullName,
      'password': password,
      'group_create': true,
      'smb': smb,
    },
  ]);

  Future<void> setUserLocked(int id, bool locked) =>
      _client.call('user.update', [
        id,
        {'locked': locked},
      ]);

  /// Changes the given fields of a user, in the middleware's names
  /// (`full_name`, `email`, `password`, `smb`, `locked`, `group`, `groups`,
  /// `shell`, `sshpubkey`, `username`). Only the changes are sent.
  Future<void> updateUser(int id, Map<String, Object?> changes) =>
      _client.call('user.update', [id, changes]);

  /// Login shells by path, e.g. `/usr/bin/zsh` -> `zsh`; empty when the
  /// server does not offer the list.
  Future<Map<String, String>> shellChoices() async {
    if (!await _catalog.has('user.shell_choices')) return {};
    try {
      final result = await _client.call('user.shell_choices', [[]]);
      return {
        if (result is Map)
          for (final e in result.entries) '${e.key}': '${e.value}',
      };
    } catch (_) {
      return {};
    }
  }

  Future<bool> canGenerateOneTimePassword() =>
      _catalog.has('auth.generate_onetime_password');

  /// A password that signs [username] in once, within 24 hours. The server
  /// never shows it again.
  Future<String> generateOneTimePassword(String username) async =>
      (await _client.call('auth.generate_onetime_password', [
        {'username': username},
      ])).toString();

  /// Deletes the user and its primary group if nothing else uses it.
  Future<void> deleteUser(int id) => _client.call('user.delete', [
    id,
    {'delete_group': true},
  ]);

  Future<List<LocalGroup>> groups({bool builtin = false}) async =>
      // Sorted here: 25.04 can't order by `name`, which it only adds after
      // reading the database (its column is `group`).
      (await _query('group.query', [
          [
            ['local', '=', true],
            if (!builtin) ['builtin', '=', false],
          ],
        ])).map(LocalGroup.fromJson).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  Future<void> createGroup(String name) => _client.call('group.create', [
    {'name': name},
  ]);

  /// Renames a group and/or sets its members (user database ids).
  Future<void> updateGroup(int id, {String? name, List<int>? members}) =>
      _client.call('group.update', [
        id,
        {'name': ?name, 'users': ?members},
      ]);

  Future<void> deleteGroup(int id) => _client.call('group.delete', [
    id,
    {'delete_users': false},
  ]);

  // API keys

  Future<List<ApiKeyInfo>> apiKeys() async =>
      (await _query('api_key.query')).map(ApiKeyInfo.fromJson).toList();

  /// Creates a key for [username] and returns the secret, which the server
  /// never shows again.
  Future<String> createApiKey(String name, String username) async {
    final result = asMap(
      await _client.call('api_key.create', [
        {'name': name, 'username': username},
      ]),
    );
    return (result['key'] ?? '').toString();
  }

  Future<void> deleteApiKey(int id) => _client.call('api_key.delete', [id]);

  // Network and certificates

  Future<NetworkSummary> networkSummary() async => NetworkSummary.fromJson(
    asMap(await _client.call('network.general.summary')),
  );

  Future<String?> hostname() async =>
      asMap(await _client.call('network.configuration.config'))['hostname']
          as String?;

  Future<List<NetInterface>> interfaces() async =>
      (await _query('interface.query')).map(NetInterface.fromJson).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  Future<List<CertificateInfo>> certificates() async =>
      (await _query('certificate.query'))
          .map(CertificateInfo.fromJson)
          .toList();

  // Updates, boot environments, power

  /// `update.status` on 25.10 and newer, `update.check_available` on 25.04.
  Future<UpdateInfo> checkForUpdate() async {
    if (await _catalog.has('update.status')) {
      return UpdateInfo.fromStatus(asMap(await _client.call('update.status')));
    }
    return UpdateInfo.fromCheck(
      asMap(await _client.call('update.check_available')),
    );
  }

  /// The update profile (release train choice); null on servers without it
  /// (25.04, where `update.update` installs an update instead).
  Future<UpdateProfiles?> updateProfiles() async {
    if (!await _catalog.has('update.profile_choices')) return null;
    final String current;
    try {
      final config = asMap(await _client.call('update.config'));
      current = (config['profile'] ?? '').toString();
    } catch (_) {
      return null;
    }
    if (current.isEmpty) return null;
    var choices = <UpdateProfile>[];
    try {
      choices = [
        for (final e in asMap(
          await _client.call('update.profile_choices'),
        ).entries)
          UpdateProfile.fromJson(e.key, asMap(e.value)),
      ];
    } catch (_) {
      // Offline: still say which profile is set.
    }
    // A read-only user sees the profile but gets no picker.
    if (!await _catalog.has('update.update')) {
      choices.removeWhere((p) => p.id != current);
    }
    return UpdateProfiles(current: current, choices: choices);
  }

  /// Only for servers where [updateProfiles] answered.
  Future<void> setUpdateProfile(String id) => _client.call('update.update', [
    {'profile': id},
  ]);

  /// Downloads and applies the update, then reboots unless [reboot] is off
  /// (the update then takes effect at the next restart). Returns the job id;
  /// the connection drops when the server restarts.
  Future<int> applyUpdate({bool reboot = true}) async {
    final method = await _catalog.has('update.run')
        ? 'update.run'
        : 'update.update';
    return asInt(
      await _client.call(method, [
        {'reboot': reboot},
      ]),
    );
  }

  Future<List<BootEnvironment>> bootEnvironments() async =>
      (await _query('boot.environment.query'))
          .map(BootEnvironment.fromJson)
          .toList()
        ..sort(
          (a, b) =>
              (b.created ?? DateTime(0)).compareTo(a.created ?? DateTime(0)),
        );

  /// Boots into [id] next time.
  Future<void> activateBootEnvironment(String id) =>
      _client.call('boot.environment.activate', [
        {'id': id},
      ]);

  Future<void> keepBootEnvironment(String id, bool keep) =>
      _client.call('boot.environment.keep', [
        {'id': id, 'value': keep},
      ]);

  Future<void> deleteBootEnvironment(String id) =>
      _client.call('boot.environment.destroy', [
        {'id': id},
      ]);

  /// Starts a reboot. Doesn't wait: the server goes away.
  Future<void> reboot() => _client.call('system.reboot', [powerReason]);

  /// Starts a shutdown. Doesn't wait: the server goes away.
  Future<void> shutdown() => _client.call('system.shutdown', [powerReason]);
}
