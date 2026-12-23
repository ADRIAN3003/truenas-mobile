import 'json.dart';

/// A bucket from `sharing.s3.query` (TrueNAS 27 and newer).
class S3Bucket {
  const S3Bucket({
    required this.id,
    required this.name,
    required this.dataset,
    required this.owner,
    required this.enabled,
    required this.locked,
    required this.readOnly,
    required this.versioning,
    required this.objectLock,
  });

  factory S3Bucket.fromJson(Map<String, dynamic> json) => S3Bucket(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    dataset: (json['dataset'] ?? '').toString(),
    owner: (json['owner'] ?? '').toString(),
    enabled: json['enabled'] != false,
    locked: json['locked'] == true,
    readOnly: json['layout'] == 'DATASET',
    versioning: (json['versioning'] ?? 'OFF').toString(),
    objectLock: json['object_lock'] == true,
  );

  final int id;
  final String name;
  final String dataset;
  final String owner;
  final bool enabled;

  /// The bucket's dataset is encrypted and locked.
  final bool locked;

  /// The `DATASET` layout: an existing dataset served read-only.
  final bool readOnly;

  /// `OFF`, `ENABLED` or `SUSPENDED`. It cannot go back to `OFF`.
  final String versioning;
  final bool objectLock;
}

/// An access key from `s3.accesskey.query`. The secret is not part of it.
class S3AccessKey {
  const S3AccessKey({
    required this.id,
    required this.name,
    required this.accessKey,
    required this.enabled,
    required this.status,
    this.username,
    this.expiresAt,
  });

  factory S3AccessKey.fromJson(Map<String, dynamic> json) => S3AccessKey(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    accessKey: (json['access_key'] ?? '').toString(),
    enabled: json['enabled'] != false,
    status: (json['status'] ?? 'ENABLED').toString(),
    username: json['username'] as String?,
    expiresAt: asDate(json['expires_at']),
  );

  final int id;
  final String name;
  final String accessKey;
  final bool enabled;

  /// `ENABLED`, `DISABLED`, `EXPIRED`, `USER_MISSING` or `SECRET_LOST`.
  final String status;
  final String? username;
  final DateTime? expiresAt;
}

/// An address the S3 service listens on, from `s3.config`.
typedef S3Listener = ({String address, int port, bool tls});
