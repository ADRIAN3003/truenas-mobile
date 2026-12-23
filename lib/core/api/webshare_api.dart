import '../models/json.dart';
import '../models/webshare.dart';
import 'entitlements.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

/// WebShare shares (TrueNAS 27 and newer). The service starts and stops
/// through `SharingApi.controlService('webshare', ...)`.
class WebShareApi {
  WebShareApi(this._client, this._catalog);

  final JsonRpcClient _client;
  final MethodCatalog _catalog;

  Future<bool> isAvailable() => _catalog.has('sharing.webshare.query');

  Future<List<WebShare>> shares() async => [
    for (final e
        in await _client.call('sharing.webshare.query') as List<dynamic>)
      WebShare.fromJson(asMap(e)),
  ];

  Future<void> create(Map<String, Object?> data) =>
      _client.call('sharing.webshare.create', [data]);

  Future<void> update(int id, Map<String, Object?> changes) =>
      _client.call('sharing.webshare.update', [id, changes]);

  Future<void> delete(int id) => _client.call('sharing.webshare.delete', [id]);

  /// Creating or enabling a share needs a licence.
  Future<String?> blocker() => licenceBlocker(_client, _catalog, 'WEBSHARE');
}
