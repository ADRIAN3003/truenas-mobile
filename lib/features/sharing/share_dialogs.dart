import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/ui.dart';
import '../../shared/theme.dart';
import '../../shared/viz_colors.dart';
import '../../shared/widgets.dart';
import 'sharing_widgets.dart';
import '../../shared/dialogs.dart';

/// One share in a list, with an enable switch.
class ShareTile extends StatelessWidget {
  const ShareTile({
    super.key,
    required this.icon,
    required this.title,
    required this.lines,
    required this.enabled,
    required this.locked,
    required this.readOnly,
    required this.onToggle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final bool enabled;
  final bool locked;
  final bool readOnly;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: IconTile(icon, AppPalette.tileBlue, size: 40),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Text(line, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (locked || readOnly)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 12,
                children: [
                  if (locked)
                    StatusLabel(
                      icon: Icons.lock,
                      color: VizColors.warning,
                      label: l10n.shareLocked,
                    ),
                  if (readOnly)
                    StatusLabel(
                      icon: Icons.visibility_outlined,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      label: l10n.shareReadOnly,
                    ),
                ],
              ),
            ),
        ],
      ),
      trailing: Semantics(
        label: l10n.shareEnabled,
        child: AppSwitch(value: enabled, onChanged: onToggle),
      ),
      onTap: onTap,
    );
  }
}

class NewShareRequest {
  const NewShareRequest({
    required this.path,
    required this.comment,
    required this.readOnly,
    this.name,
    this.purpose,
  });

  final String? name;

  /// SMB on 25.10 and newer only.
  final String? purpose;
  final String path;
  final String comment;
  final bool readOnly;
}

/// Asks for a new share's folder, description, and (for SMB) name.
/// NFS also gets a read-only switch.
class NewShareDialog extends StatefulWidget {
  const NewShareDialog({
    super.key,
    required this.paths,
    required this.withName,
    this.purposes = const [],
  });

  final List<String> paths;

  /// SMB share purposes to choose from; empty hides the field.
  final List<String> purposes;

  /// SMB shares have a name; NFS exports are named by their path.
  final bool withName;

  @override
  State<NewShareDialog> createState() => _NewShareDialogState();
}

class _NewShareDialogState extends State<NewShareDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _comment = TextEditingController();
  late String? _path = widget.paths.firstOrNull;
  bool _nameEdited = false;
  bool _readOnly = false;
  late String? _purpose = widget.purposes.firstOrNull;

  @override
  void initState() {
    super.initState();
    _suggestName();
  }

  @override
  void dispose() {
    _name.dispose();
    _comment.dispose();
    super.dispose();
  }

  /// Uses the folder's last component as the share name until edited.
  void _suggestName() {
    final path = _path;
    if (!_nameEdited && path != null) _name.text = path.split('/').last;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final path = _path;
    return AppDialog(
      title: Text(l10n.shareCreate),
      content: path == null
          ? Text(l10n.shareNoDatasets)
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    SharePathField(
                      paths: widget.paths,
                      value: path,
                      onChanged: (p) => setState(() {
                        _path = p;
                        _suggestName();
                      }),
                    ),
                    if (widget.withName) ...[
                      TextFormField(
                        key: const Key('shareName'),
                        controller: _name,
                        autocorrect: false,
                        decoration: InputDecoration(labelText: l10n.shareName),
                        onChanged: (_) => _nameEdited = true,
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? l10n.validationRequired
                            : null,
                      ),
                    ],
                    TextFormField(
                      controller: _comment,
                      decoration: InputDecoration(labelText: l10n.shareComment),
                    ),
                    if (_purpose case final purpose?)
                      DropdownButtonFormField<String>(
                        key: const Key('sharePurpose'),
                        style: Theme.of(context).textTheme.bodyLarge,
                        initialValue: purpose,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.sharePurpose,
                          helperText: _purposeText(l10n, purpose).$2,
                          helperMaxLines: 4,
                        ),
                        items: [
                          for (final p in widget.purposes)
                            DropdownMenuItem(
                              value: p,
                              child: Text(
                                _purposeText(l10n, p).$1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (p) => setState(() => _purpose = p),
                      ),
                    if (!widget.withName)
                      AppSwitchTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.shareReadOnly),
                        value: _readOnly,
                        onChanged: (v) => setState(() => _readOnly = v),
                      ),
                  ],
                ),
              ),
            ),
      actions: [
        dialogAction(
          context,
          label: path == null ? l10n.close : l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        if (path != null)
          dialogAction(
            context,
            label: l10n.create,
            primary: true,
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                NewShareRequest(
                  name: widget.withName ? _name.text.trim() : null,
                  path: path,
                  comment: _comment.text.trim(),
                  readOnly: _readOnly,
                  purpose: _purpose,
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Name and one-line explanation of an SMB share purpose.
(String, String) _purposeText(AppLocalizations l10n, String purpose) =>
    switch (purpose) {
      'TIMEMACHINE_SHARE' => (
        l10n.sharePurposeTimeMachine,
        l10n.sharePurposeTimeMachineHelp,
      ),
      'MULTIPROTOCOL_SHARE' => (
        l10n.sharePurposeMultiprotocol,
        l10n.sharePurposeMultiprotocolHelp,
      ),
      'PRIVATE_DATASETS_SHARE' => (
        l10n.sharePurposePrivate,
        l10n.sharePurposePrivateHelp,
      ),
      'TIME_LOCKED_SHARE' => (
        l10n.sharePurposeTimeLocked,
        l10n.sharePurposeTimeLockedHelp,
      ),
      'FCP_SHARE' => (l10n.sharePurposeFcp, l10n.sharePurposeFcpHelp),
      'VEEAM_REPOSITORY_SHARE' => (
        l10n.sharePurposeVeeam,
        l10n.sharePurposeVeeamHelp,
      ),
      _ => (l10n.sharePurposeDefault, l10n.sharePurposeDefaultHelp),
    };

class ShareEditResult {
  const ShareEditResult({
    required this.comment,
    required this.enabled,
    required this.readOnly,
    this.browsable,
    this.delete = false,
  });

  const ShareEditResult.delete()
    : comment = '',
      enabled = false,
      readOnly = false,
      browsable = null,
      delete = true;

  final String comment;
  final bool enabled;
  final bool readOnly;

  /// SMB only.
  final bool? browsable;
  final bool delete;
}

/// Edits the settings both SMB and NFS shares have; [browsable] is shown
/// only when given (SMB).
class ShareEditDialog extends StatefulWidget {
  const ShareEditDialog({
    super.key,
    required this.title,
    required this.comment,
    required this.enabled,
    required this.readOnly,
    this.browsable,
  });

  final String title;
  final String comment;
  final bool enabled;
  final bool readOnly;
  final bool? browsable;

  @override
  State<ShareEditDialog> createState() => _ShareEditDialogState();
}

class _ShareEditDialogState extends State<ShareEditDialog> {
  late final _comment = TextEditingController(text: widget.comment);
  late bool _enabled = widget.enabled;
  late bool _readOnly = widget.readOnly;
  late bool? _browsable = widget.browsable;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: Text(widget.title, overflow: TextOverflow.ellipsis),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _comment,
              decoration: InputDecoration(labelText: l10n.shareComment),
            ),
            const SizedBox(height: 12),
            AppSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.shareEnabled),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            AppSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.shareReadOnly),
              value: _readOnly,
              onChanged: (v) => setState(() => _readOnly = v),
            ),
            if (_browsable != null)
              AppSwitchTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.shareBrowsable),
                value: _browsable!,
                onChanged: (v) => setState(() => _browsable = v),
              ),
          ],
        ),
      ),
      actions: [
        dialogAction(
          context,
          label: l10n.shareDelete,
          destructive: true,
          onPressed: () =>
              Navigator.pop(context, const ShareEditResult.delete()),
        ),
        dialogAction(
          context,
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        dialogAction(
          context,
          label: l10n.save,
          primary: true,
          onPressed: () => Navigator.pop(
            context,
            ShareEditResult(
              comment: _comment.text.trim(),
              enabled: _enabled,
              readOnly: _readOnly,
              browsable: _browsable,
            ),
          ),
        ),
      ],
    );
  }
}
