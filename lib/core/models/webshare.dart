import 'json.dart';

/// A share from `sharing.webshare.query` (TrueNAS 27 and newer).
class WebShare {
  const WebShare({
    required this.id,
    required this.name,
    required this.path,
    required this.enabled,
    required this.isHomeBase,
    required this.locked,
  });

  factory WebShare.fromJson(Map<String, dynamic> json) => WebShare(
    id: asInt(json['id']),
    name: (json['name'] ?? '').toString(),
    path: (json['path'] ?? '').toString(),
    enabled: json['enabled'] != false,
    isHomeBase: json['is_home_base'] == true,
    locked: json['locked'] == true,
  );

  final int id;
  final String name;
  final String path;
  final bool enabled;

  /// Users' home folders are made under this share. Only one share can be.
  final bool isHomeBase;

  /// The share's dataset is encrypted and locked.
  final bool locked;
}
