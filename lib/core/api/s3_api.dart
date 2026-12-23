import '../models/json.dart';
import '../models/s3.dart';
import 'entitlements.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

/// Object storage: buckets, access keys and where the S3 service listens
/// (TrueNAS 27 and newer). The service itself starts and stops like any
/// other, through `SharingApi.controlService('s3', ...)`.
class S3Api {
  S3Api(this._client, this._catalog);

  final JsonRpcClient _client;
  final MethodCatalog _catalog;

  Future<bool> isAvailable() => _catalog.has('sharing.s3.query');

  Future<List<Map<String, dynamic>>> _query(String method) async => [
    for (final e in await _client.call(method) as List<dynamic>) asMap(e),
  ];

  Future<List<S3Bucket>> buckets() async =>
      (await _query('sharing.s3.query')).map(S3Bucket.fromJson).toList();

  Future<void> createBucket(Map<String, Object?> data) =>
      _client.call('sharing.s3.create', [data]);

  Future<void> updateBucket(int id, Map<String, Object?> changes) =>
      _client.call('sharing.s3.update', [id, changes]);

  /// Stops serving the bucket. Its dataset and objects stay on the pool.
  Future<void> deleteBucket(int id) => _client.call('sharing.s3.delete', [id]);

  /// Null when this account or server cannot list access keys.
  Future<List<S3AccessKey>?> accessKeys() async {
    if (!await _catalog.has('s3.accesskey.query')) return null;
    return (await _query('s3.accesskey.query'))
        .map(S3AccessKey.fromJson)
        .toList();
  }

  /// Returns the new key's id and secret. The server does not show the
  /// secret again.
  Future<({String accessKey, String secret})> createAccessKey(
    String name,
    String username,
  ) async {
    final result = asMap(
      await _client.call('s3.accesskey.create', [
        {'name': name, 'username': username},
      ]),
    );
    return (
      accessKey: (result['access_key'] ?? '').toString(),
      secret: (result['secret'] ?? '').toString(),
    );
  }

  Future<void> setAccessKeyEnabled(int id, bool enabled) =>
      _client.call('s3.accesskey.update', [
        id,
        {'enabled': enabled},
      ]);

  Future<void> deleteAccessKey(int id) =>
      _client.call('s3.accesskey.delete', [id]);

  /// Where the service listens. None listed means every address on port
  /// 9000 without TLS. Null when the server does not say.
  Future<List<S3Listener>?> listeners() async {
    if (!await _catalog.has('s3.config')) return null;
    try {
      final config = asMap(await _client.call('s3.config'));
      return [
        for (final e in config['listeners'] as List<dynamic>? ?? const [])
          (
            address: (asMap(e)['address'] ?? '').toString(),
            port: asInt(asMap(e)['port']),
            tls: asMap(e)['tls'] == true,
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<String?> versioningBlocker() =>
      licenceBlocker(_client, _catalog, 'S3_VERSIONING');
}
