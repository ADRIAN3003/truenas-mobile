import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/s3.dart';
import '../../core/models/sharing.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/viz_colors.dart';
import '../../shared/widgets.dart';
import '../storage/storage_helpers.dart';
import '../system/api_keys_screen.dart' show NewKeyDialog;
import 's3_dialogs.dart';
import 'share_dialogs.dart';
import 'sharing_widgets.dart';

typedef _S3Data = ({
  List<S3Bucket> buckets,
  List<S3AccessKey>? keys,
  List<S3Listener>? listeners,
  ServiceEntry? service,
});

/// Object storage: the buckets and access keys of the S3 service.
class S3Screen extends StatefulWidget {
  const S3Screen({super.key, required this.session});

  final TrueNasSession session;

  @override
  State<S3Screen> createState() => _S3ScreenState();
}

class _S3ScreenState extends State<S3Screen> with LoadState<S3Screen, _S3Data> {
  TrueNasSession get _session => widget.session;

  @override
  Future<_S3Data> fetch() async {
    final (buckets, keys, listeners, services) = await (
      _session.s3.buckets(),
      _session.s3.accessKeys(),
      _session.s3.listeners(),
      _session.sharing.services(),
    ).wait;
    return (
      buckets: buckets,
      keys: keys,
      listeners: listeners,
      service: services.where((s) => s.service == 's3').firstOrNull,
    );
  }

  /// Accounts that may own a bucket or a key. Root may not.
  Future<List<String>> _usernames() async => [
    for (final user in await _session.system.users())
      if (user.uid != 0 && !user.locked) user.username,
  ];

  /// Runs [action], then reloads when it worked.
  Future<void> _run(Future<void> Function() action, String success) async {
    final ok = await runWithFeedback(context, action, success: success);
    if (ok) await load();
  }

  Future<void> _createBucket() async {
    late List<String> owners, datasets;
    String? blocker;
    final ready = await runWithFeedback(context, () async {
      owners = await _usernames();
      datasets = [
        for (final path in await shareablePaths(_session))
          if (path.startsWith('/mnt/')) path.substring('/mnt/'.length),
      ];
      blocker = await _session.s3.versioningBlocker();
    });
    if (!ready || !mounted) return;
    final result = await showAppDialog<EditResult>(
      context: context,
      builder: (_) => BucketDialog(
        owners: owners,
        datasets: datasets,
        versioningBlocker: blocker,
      ),
    );
    final data = result?.changes;
    if (data == null || !mounted) return;
    await _run(
      () => _session.s3.createBucket(data),
      AppLocalizations.of(context).s3BucketCreated,
    );
  }

  Future<void> _editBucket(S3Bucket bucket) async {
    final l10n = AppLocalizations.of(context);
    late List<String> owners;
    String? blocker;
    final ready = await runWithFeedback(context, () async {
      owners = await _usernames();
      blocker = await _session.s3.versioningBlocker();
    });
    if (!ready || !mounted) return;
    final result = await showAppDialog<EditResult>(
      context: context,
      builder: (_) => BucketDialog(
        bucket: bucket,
        owners: {bucket.owner, ...owners}.toList(),
        versioningBlocker: blocker,
      ),
    );
    if (result == null || !mounted) return;
    final changes = result.changes;
    if (changes == null) {
      final confirmed = await confirmAction(
        context,
        title: l10n.s3BucketDeleteTitle(bucket.name),
        body: l10n.s3BucketDeleteBody(bucket.dataset),
        confirmLabel: l10n.delete,
        cancelLabel: l10n.cancel,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
      await _run(
        () => _session.s3.deleteBucket(bucket.id),
        l10n.s3BucketDeleted,
      );
    } else if (changes.isNotEmpty) {
      await _run(
        () => _session.s3.updateBucket(bucket.id, changes),
        l10n.s3BucketSaved,
      );
    }
  }

  Future<void> _createKey() async {
    final l10n = AppLocalizations.of(context);
    late List<String> usernames;
    if (!await runWithFeedback(context, () async {
          usernames = await _usernames();
        }) ||
        !mounted) {
      return;
    }
    final request = await showAppDialog<(String, String)>(
      context: context,
      builder: (_) => NewKeyDialog(
        title: l10n.s3AddKey,
        usernames: usernames,
        initialUser: usernames.firstOrNull,
      ),
    );
    if (request == null || !mounted) return;
    ({String accessKey, String secret})? key;
    final ok = await runWithFeedback(context, () async {
      key = await _session.s3.createAccessKey(request.$1, request.$2);
    });
    if (!ok || !mounted) return;
    await showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          S3SecretDialog(accessKey: key!.accessKey, secret: key!.secret),
    );
    if (mounted) await load();
  }

  Future<void> _keyAction(S3AccessKey key, bool delete) async {
    final l10n = AppLocalizations.of(context);
    if (!delete) {
      await _run(
        () => _session.s3.setAccessKeyEnabled(key.id, !key.enabled),
        key.enabled ? l10n.s3KeyDisabled : l10n.s3KeyEnabled,
      );
      return;
    }
    final confirmed = await confirmAction(
      context,
      title: l10n.s3KeyDeleteTitle(key.name),
      body: l10n.s3KeyDeleteBody,
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(() => _session.s3.deleteAccessKey(key.id), l10n.s3KeyDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.s3Title)),
      body: AsyncBody<_S3Data>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (data) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (data.service case final service?
                when !service.running && data.buckets.isNotEmpty)
              ServiceStoppedBanner(
                service: service,
                message: l10n.s3ServiceStopped,
                onStart: () async {
                  await startService(context, _session, service);
                  await load();
                },
              ),
            if (data.listeners case final listeners?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  listeners.isEmpty
                      ? l10n.s3ListensDefault
                      : l10n.s3Listens(
                          [
                            for (final l in listeners)
                              '${l.address.contains(':') ? '[${l.address}]' : l.address}'
                                  ':${l.port} (${l.tls ? 'HTTPS' : 'HTTP'})',
                          ].join(', '),
                        ),
                  style: TextStyle(color: AppPalette.of(context).muted),
                ),
              ),
            ...groupedSection(
              l10n.s3Buckets,
              indent: 72,
              empty: l10n.s3NoBuckets,
              trailing: IconButton(
                tooltip: l10n.s3AddBucket,
                icon: const Icon(Icons.add),
                onPressed: _createBucket,
              ),
              [
                for (final bucket in data.buckets)
                  ShareTile(
                    icon: Icons.inventory_2_outlined,
                    title: bucket.name,
                    lines: [
                      bucket.dataset,
                      [
                        l10n.s3OwnedBy(bucket.owner),
                        if (bucket.versioning == 'ENABLED') l10n.s3VersioningOn,
                      ].join(' · '),
                    ],
                    enabled: bucket.enabled,
                    locked: bucket.locked,
                    readOnly: bucket.readOnly,
                    onToggle: (v) => _run(
                      () => _session.s3.updateBucket(bucket.id, {'enabled': v}),
                      l10n.s3BucketSaved,
                    ),
                    onTap: () => _editBucket(bucket),
                  ),
              ],
            ),
            if (data.keys case final keys?)
              ...groupedSection(
                l10n.s3Keys,
                indent: 72,
                empty: l10n.s3NoKeys,
                trailing: IconButton(
                  tooltip: l10n.s3AddKey,
                  icon: const Icon(Icons.add),
                  onPressed: _createKey,
                ),
                [
                  for (final key in keys)
                    _KeyTile(accessKey: key, onAction: _keyAction),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _KeyTile extends StatelessWidget {
  const _KeyTile({required this.accessKey, required this.onAction});

  final S3AccessKey accessKey;
  final void Function(S3AccessKey key, bool delete) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final problem = switch (accessKey.status) {
      'ENABLED' => null,
      'DISABLED' => l10n.shareDisabled,
      'EXPIRED' => l10n.s3KeyExpired,
      'USER_MISSING' => l10n.s3KeyUserMissing,
      'SECRET_LOST' => l10n.s3KeySecretLost,
      final other => other,
    };
    // The server refuses to change a key whose expiry is past. A disabled one
    // is reported as DISABLED, so the date counts too.
    final expired =
        accessKey.status == 'EXPIRED' ||
        (accessKey.expiresAt?.isBefore(DateTime.now()) ?? false);
    return DetailRow(
      leading: const IconTile(
        Icons.key_rounded,
        AppPalette.tileOrange,
        size: 40,
      ),
      title: accessKey.name,
      trailing: AppPopupMenu<bool>(
        onSelected: (delete) => onAction(accessKey, delete),
        entries: [
          if (!expired)
            menuEntry(
              false,
              accessKey.enabled ? l10n.s3KeyDisable : l10n.s3KeyEnable,
            ),
          menuEntry(true, l10n.delete, destructive: true),
        ],
      ),
      details: [
        Text(accessKey.accessKey),
        Text(
          [
            ?accessKey.username,
            if (accessKey.expiresAt case final expires?)
              l10n.apiKeyExpires(DateFormat.yMMMd(locale).format(expires)),
          ].join(' · '),
        ),
        if (problem != null)
          StatusLabel(
            icon: Icons.block,
            color: VizColors.warning,
            label: problem,
          ),
      ],
    );
  }
}
