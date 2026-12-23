import '../models/json.dart';
import 'json_rpc_client.dart';
import 'method_catalog.dart';

/// Why this server's licence does not allow [feature] (`WEBSHARE`,
/// `S3_VERSIONING`), in the server's own words. Null when it does, or when
/// the server cannot say.
Future<String?> licenceBlocker(
  JsonRpcClient client,
  MethodCatalog catalog,
  String feature,
) async {
  if (!await catalog.has('truenas.entitlements.check')) return null;
  try {
    final result = asMap(
      await client.call('truenas.entitlements.check', [feature]),
    );
    return result['entitled'] == false
        ? (result['message'] ?? '').toString()
        : null;
  } catch (_) {
    return null;
  }
}
