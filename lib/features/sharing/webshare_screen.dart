import 'package:flutter/material.dart';

import '../../core/models/sharing.dart';
import '../../core/models/webshare.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/widgets.dart';
import '../storage/storage_helpers.dart';
import 'share_dialogs.dart';
import 'sharing_widgets.dart';

typedef _WebShareData = ({
  List<WebShare> shares,
  ServiceEntry? service,
  String? blocker,
});

/// WebShare shares: list, add, edit, enable/disable and delete.
class WebShareScreen extends StatefulWidget {
  const WebShareScreen({super.key, required this.session});

  final TrueNasSession session;

  @override
  State<WebShareScreen> createState() => _WebShareScreenState();
}

class _WebShareScreenState extends State<WebShareScreen>
    with LoadState<WebShareScreen, _WebShareData> {
  TrueNasSession get _session => widget.session;

  @override
  Future<_WebShareData> fetch() async {
    final (shares, services, blocker) = await (
      _session.webshare.shares(),
      _session.sharing.services(),
      _session.webshare.blocker(),
    ).wait;
    return (
      shares: shares,
      service: services.where((s) => s.service == 'webshare').firstOrNull,
      blocker: blocker,
    );
  }

  /// Runs [action], then reloads when it worked.
  Future<void> _run(Future<void> Function() action, String success) async {
    final ok = await runWithFeedback(context, action, success: success);
    if (ok) await load();
  }

  Future<EditResult?> _ask([WebShare? share]) async {
    late List<String> paths;
    final ready = await runWithFeedback(context, () async {
      paths = await shareablePaths(_session);
    });
    if (!ready || !mounted) return null;
    return showAppDialog<EditResult>(
      context: context,
      builder: (_) => _WebShareDialog(share: share, paths: paths),
    );
  }

  Future<void> _create() async {
    final data = (await _ask())?.changes;
    if (data == null || !mounted) return;
    await _run(
      () => _session.webshare.create(data),
      AppLocalizations.of(context).shareCreated,
    );
  }

  Future<void> _edit(WebShare share) async {
    final l10n = AppLocalizations.of(context);
    final result = await _ask(share);
    if (result == null || !mounted) return;
    final changes = result.changes;
    if (changes == null) {
      final confirmed = await confirmAction(
        context,
        title: l10n.shareDeleteTitle(share.name),
        body: l10n.shareDeleteBody(share.path),
        confirmLabel: l10n.delete,
        cancelLabel: l10n.cancel,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
      await _run(() => _session.webshare.delete(share.id), l10n.shareDeleted);
    } else if (changes.isNotEmpty) {
      await _run(
        () => _session.webshare.update(share.id, changes),
        l10n.shareSaved,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = TextStyle(color: AppPalette.of(context).muted);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.webshareTitle)),
      floatingActionButton: data == null || data!.blocker != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: Text(l10n.shareCreate),
            ),
      body: AsyncBody<_WebShareData>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (data) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          children: [
            if (data.blocker case final blocker?)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(l10n.webshareUnlicensed),
                  subtitle: Text(blocker),
                ),
              ),
            if (data.service case final service?
                when !service.running && data.shares.isNotEmpty)
              ServiceStoppedBanner(
                service: service,
                onStart: () async {
                  await startService(context, _session, service);
                  await load();
                },
              ),
            if (data.shares.isEmpty) EmptyCard(l10n.sharesEmpty),
            if (data.shares.isNotEmpty)
              GroupedCard(
                children: [
                  for (final share in data.shares)
                    ShareTile(
                      icon: Icons.language_rounded,
                      title: share.name,
                      lines: [
                        share.path,
                        if (share.isHomeBase) l10n.webshareHomeBase,
                      ],
                      enabled: share.enabled,
                      locked: share.locked,
                      readOnly: false,
                      onToggle: (v) => _run(
                        () =>
                            _session.webshare.update(share.id, {'enabled': v}),
                        l10n.shareSaved,
                      ),
                      onTap: () => _edit(share),
                    ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(l10n.webshareAccessHint, style: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Creates a share, or edits [share]. Answers with the fields to send.
class _WebShareDialog extends StatefulWidget {
  const _WebShareDialog({required this.share, required this.paths});

  final WebShare? share;
  final List<String> paths;

  @override
  State<_WebShareDialog> createState() => _WebShareDialogState();
}

class _WebShareDialogState extends State<_WebShareDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.share?.name);

  /// The share's own folder may be below a dataset, so it is kept in the list.
  late final List<String> _paths = {
    ?widget.share?.path,
    ...widget.paths,
  }.toList();
  late String? _path = _paths.firstOrNull;
  late bool _enabled = widget.share?.enabled ?? true;
  late bool _homeBase = widget.share?.isHomeBase ?? false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Map<String, Object?> _fields(String path) {
    final share = widget.share;
    final name = _name.text.trim();
    if (share == null) {
      return {'name': name, 'path': path, 'is_home_base': _homeBase};
    }
    return {
      if (name != share.name) 'name': name,
      if (path != share.path) 'path': path,
      if (_enabled != share.enabled) 'enabled': _enabled,
      if (_homeBase != share.isHomeBase) 'is_home_base': _homeBase,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final share = widget.share;
    final path = _path;
    return AppDialog(
      title: Text(share?.name ?? l10n.shareCreate),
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
                      paths: _paths,
                      value: path,
                      onChanged: (p) => setState(() => _path = p),
                    ),
                    TextFormField(
                      key: const Key('shareName'),
                      controller: _name,
                      autocorrect: false,
                      decoration: InputDecoration(labelText: l10n.shareName),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? l10n.validationRequired
                          : null,
                    ),
                    AppSwitchTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.webshareHomeBase),
                      subtitle: Text(l10n.webshareHomeBaseHint),
                      value: _homeBase,
                      onChanged: (v) => setState(() => _homeBase = v),
                    ),
                    if (share != null)
                      AppSwitchTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.shareEnabled),
                        value: _enabled,
                        onChanged: (v) => setState(() => _enabled = v),
                      ),
                  ],
                ),
              ),
            ),
      actions: [
        if (share != null)
          dialogAction(
            context,
            label: l10n.delete,
            destructive: true,
            onPressed: () => Navigator.pop(context, const EditResult.delete()),
          ),
        dialogAction(
          context,
          label: path == null ? l10n.close : l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        if (path != null)
          dialogAction(
            context,
            label: share == null ? l10n.create : l10n.save,
            primary: true,
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(context, EditResult(_fields(path)));
            },
          ),
      ],
    );
  }
}
