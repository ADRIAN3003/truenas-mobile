import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/s3.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import 'sharing_widgets.dart';

final _bucketName = RegExp(r'^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$');

/// Creates a bucket, or edits [bucket]. Answers with the fields to send.
class BucketDialog extends StatefulWidget {
  const BucketDialog({
    super.key,
    required this.owners,
    this.datasets = const [],
    this.bucket,
    this.versioningBlocker,
  });

  final List<String> owners;

  /// Dataset names to create in, or to serve. Only for a new bucket.
  final List<String> datasets;
  final S3Bucket? bucket;

  /// Why the licence does not allow versioning, or null when it does.
  final String? versioningBlocker;

  @override
  State<BucketDialog> createState() => _BucketDialogState();
}

class _BucketDialogState extends State<BucketDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late String? _owner = widget.bucket?.owner ?? widget.owners.firstOrNull;
  late String? _dataset = widget.datasets.firstOrNull;
  late bool _existing = widget.bucket?.readOnly ?? false;
  late bool _enabled = widget.bucket?.enabled ?? true;
  late bool _versioning = widget.bucket?.versioning == 'ENABLED';

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Map<String, Object?> _fields() {
    final bucket = widget.bucket;
    if (bucket == null) {
      final name = _name.text.trim();
      return {
        'name': name,
        'owner': _owner,
        if (_existing) 'layout': 'DATASET',
        'dataset': _existing ? _dataset : '$_dataset/$name',
        if (!_existing && _versioning) 'versioning': 'ENABLED',
      };
    }
    return {
      if (_owner != bucket.owner) 'owner': _owner,
      if (_enabled != bucket.enabled) 'enabled': _enabled,
      if (_versioning != (bucket.versioning == 'ENABLED'))
        'versioning': _versioning ? 'ENABLED' : 'SUSPENDED',
    };
  }

  /// The versioning switch, or why there is none.
  Widget? _versioningField(AppLocalizations l10n) {
    final bucket = widget.bucket;
    // A read-only bucket has no versions, and a locked one keeps its own.
    if (_existing || (bucket?.objectLock ?? false)) return null;
    // Only turning it on for the first time needs the licence.
    final blocker = (bucket?.versioning ?? 'OFF') == 'OFF'
        ? widget.versioningBlocker
        : null;
    if (blocker != null) {
      return Text(
        '${l10n.s3VersioningUnlicensed} $blocker',
        style: TextStyle(color: AppPalette.of(context).muted),
      );
    }
    return AppSwitchTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.s3Versioning),
      subtitle: Text(l10n.s3VersioningHint),
      value: _versioning,
      onChanged: (v) => setState(() => _versioning = v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bucket = widget.bucket;
    final theme = Theme.of(context);
    final blocked = widget.owners.isEmpty
        ? l10n.s3NoUsers
        : bucket == null && widget.datasets.isEmpty
        ? l10n.shareNoDatasets
        : null;
    return AppDialog(
      title: Text(bucket?.name ?? l10n.s3AddBucket),
      content: blocked != null
          ? Text(blocked)
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (bucket == null)
                      TextFormField(
                        key: const Key('bucketName'),
                        controller: _name,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: l10n.s3BucketName,
                          errorMaxLines: 4,
                        ),
                        validator: (v) {
                          final name = (v ?? '').trim();
                          return _bucketName.hasMatch(name) &&
                                  !name.contains('..')
                              ? null
                              : l10n.s3BucketNameRule;
                        },
                      ),
                    DropdownButtonFormField<String>(
                      style: theme.textTheme.bodyLarge,
                      initialValue: _owner,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.s3Owner),
                      items: [
                        for (final owner in widget.owners)
                          DropdownMenuItem(value: owner, child: Text(owner)),
                      ],
                      onChanged: (v) => setState(() => _owner = v),
                    ),
                    if (bucket == null) ...[
                      AppSwitchTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.s3Existing),
                        subtitle: Text(l10n.s3ExistingHint),
                        value: _existing,
                        onChanged: (v) => setState(() => _existing = v),
                      ),
                      DropdownButtonFormField<String>(
                        style: theme.textTheme.bodyLarge,
                        initialValue: _dataset,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _existing
                              ? l10n.s3Dataset
                              : l10n.s3ParentDataset,
                          helperText: _existing || _name.text.trim().isEmpty
                              ? null
                              : l10n.s3NewDataset(
                                  '$_dataset/${_name.text.trim()}',
                                ),
                          helperMaxLines: 4,
                        ),
                        items: [
                          for (final dataset in widget.datasets)
                            DropdownMenuItem(
                              value: dataset,
                              child: Text(
                                dataset,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _dataset = v),
                      ),
                    ] else
                      AppSwitchTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.shareEnabled),
                        value: _enabled,
                        onChanged: (v) => setState(() => _enabled = v),
                      ),
                    ?_versioningField(l10n),
                  ],
                ),
              ),
            ),
      actions: [
        if (bucket != null)
          dialogAction(
            context,
            label: l10n.delete,
            destructive: true,
            onPressed: () => Navigator.pop(context, const EditResult.delete()),
          ),
        dialogAction(
          context,
          label: blocked == null ? l10n.cancel : l10n.close,
          onPressed: () => Navigator.pop(context),
        ),
        if (blocked == null)
          dialogAction(
            context,
            label: bucket == null ? l10n.create : l10n.save,
            primary: true,
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(context, EditResult(_fields()));
            },
          ),
      ],
    );
  }
}

/// Shows a new access key and its secret, which the server never returns
/// again.
class S3SecretDialog extends StatelessWidget {
  const S3SecretDialog({
    super.key,
    required this.accessKey,
    required this.secret,
  });

  final String accessKey;
  final String secret;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Widget value(String label, String text) => Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              SelectableText(
                text,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: '${l10n.copy}: $label',
          icon: const Icon(Icons.copy),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.s3Copied(label))),
            );
          },
        ),
      ],
    );
    return AppDialog(
      title: Text(l10n.s3KeyCreatedTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(l10n.s3KeyCreatedBody),
            value(l10n.s3AccessKeyId, accessKey),
            value(l10n.s3SecretKey, secret),
          ],
        ),
      ),
      actions: [
        dialogAction(
          context,
          label: l10n.done,
          primary: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
