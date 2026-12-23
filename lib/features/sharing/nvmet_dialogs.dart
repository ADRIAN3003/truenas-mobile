import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/ui.dart';
import '../workloads/vm_form_fields.dart';
import 'sharing_widgets.dart';

/// A dialog form that pops with [result] once its fields are valid. With
/// [unavailable] it only explains why there is nothing to fill in.
class _FormDialog<T> extends StatefulWidget {
  const _FormDialog({
    required this.title,
    required this.action,
    required this.fields,
    required this.result,
    this.unavailable = false,
  });

  final String title;
  final String action;
  final List<Widget> fields;
  final T Function() result;
  final bool unavailable;

  @override
  State<_FormDialog<T>> createState() => _FormDialogState<T>();
}

class _FormDialogState<T> extends State<_FormDialog<T>> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: widget.fields,
          ),
        ),
      ),
      actions: [
        dialogAction(
          context,
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        dialogAction(
          context,
          label: widget.action,
          primary: true,
          onPressed: widget.unavailable
              ? null
              : () {
                  if (!_formKey.currentState!.validate()) return;
                  Navigator.pop(context, widget.result());
                },
        ),
      ],
    );
  }
}

/// Asks for one line of text: a subsystem's name or a host's NQN.
class NvmetTextDialog extends StatefulWidget {
  const NvmetTextDialog({
    super.key,
    required this.title,
    required this.label,
    required this.action,
    this.initial = '',
    this.helper,
  });

  final String title;
  final String label;
  final String action;
  final String initial;
  final String? helper;

  @override
  State<NvmetTextDialog> createState() => _NvmetTextDialogState();
}

class _NvmetTextDialogState extends State<NvmetTextDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FormDialog<String>(
    title: widget.title,
    action: widget.action,
    result: () => _text.text.trim(),
    fields: [
      vmTextField(
        context,
        controller: _text,
        label: widget.label,
        helper: widget.helper,
      ),
    ],
  );
}

typedef NewNvmetNamespace = ({bool zvol, String path, int? fileSize});

/// Picks what to share: an unused zvol, or a file in a dataset's folder.
class NvmetNamespaceDialog extends StatefulWidget {
  const NvmetNamespaceDialog({
    super.key,
    required this.zvols,
    required this.folders,
  });

  /// Path to description; null when the server can't list zvols.
  final Map<String, String>? zvols;

  /// Mount points a file can go in.
  final List<String> folders;

  @override
  State<NvmetNamespaceDialog> createState() => _NvmetNamespaceDialogState();
}

class _NvmetNamespaceDialogState extends State<NvmetNamespaceDialog> {
  late bool _zvol = widget.zvols?.isNotEmpty ?? false;
  late String? _zvolPath = widget.zvols?.keys.firstOrNull;
  late String? _folder = widget.folders.firstOrNull;
  final _name = TextEditingController();
  final _size = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zvols = widget.zvols;
    final folder = _folder;
    return _FormDialog<NewNvmetNamespace>(
      title: l10n.nvmetAddStorage,
      action: l10n.create,
      unavailable: (_zvol ? _zvolPath : folder) == null,
      result: () {
        if (_zvol) return (zvol: true, path: _zvolPath!, fileSize: null);
        final size = int.tryParse(_size.text.trim());
        return (
          zvol: false,
          path: '$folder/${_name.text.trim()}',
          fileSize: size == null ? null : gibToBytes(size),
        );
      },
      fields: [
        if (zvols != null)
          AppSegments<bool>(
            inGlass: true,
            values: const [true, false],
            labels: [l10n.nvmetZvol, l10n.nvmetFile],
            selected: _zvol,
            onChanged: (v) => setState(() => _zvol = v),
          ),
        if (_zvol && _zvolPath == null)
          Text(l10n.nvmetNoZvols)
        else if (_zvol)
          vmChoiceField(
            label: l10n.nvmetZvol,
            value: _zvolPath,
            options: zvols!,
            onChanged: (v) => setState(() => _zvolPath = v),
          )
        else if (folder == null)
          Text(l10n.shareNoDatasets)
        else ...[
          SharePathField(
            paths: widget.folders,
            value: folder,
            onChanged: (v) => setState(() => _folder = v),
          ),
          TextFormField(
            key: const Key('nvmetFileName'),
            controller: _name,
            autocorrect: false,
            decoration: InputDecoration(labelText: l10n.nvmetFileName),
            validator: (v) {
              final name = (v ?? '').trim();
              return name.isEmpty || name.contains('/')
                  ? l10n.nvmetFileNameInvalid
                  : null;
            },
          ),
          vmNumberField(
            context,
            controller: _size,
            label: l10n.nvmetFileSize,
            helper: l10n.nvmetFileSizeHelp,
            optional: true,
          ),
        ],
      ],
    );
  }
}

typedef NewNvmetPort = ({String address, int port});

/// A new TCP port: one of the server's fixed [addresses], or a typed one
/// when it lists none (DHCP), and a port number.
class NvmetPortDialog extends StatefulWidget {
  const NvmetPortDialog({super.key, required this.addresses});

  final Map<String, String> addresses;

  @override
  State<NvmetPortDialog> createState() => _NvmetPortDialogState();
}

class _NvmetPortDialogState extends State<NvmetPortDialog> {
  late String? _choice = widget.addresses.keys.firstOrNull;
  final _typed = TextEditingController();
  final _port = TextEditingController(text: '4420');

  @override
  void dispose() {
    _typed.dispose();
    _port.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _FormDialog<NewNvmetPort>(
      title: l10n.nvmetAddPort,
      action: l10n.create,
      result: () => (
        address: _choice ?? _typed.text.trim(),
        port: int.parse(_port.text.trim()),
      ),
      fields: [
        if (widget.addresses.isEmpty)
          vmTextField(
            context,
            controller: _typed,
            label: l10n.nvmetPortAddress,
            helper: l10n.nvmetPortAddressHelp,
          )
        else
          vmChoiceField(
            label: l10n.nvmetPortAddress,
            value: _choice,
            options: widget.addresses,
            onChanged: (v) => setState(() => _choice = v),
          ),
        // The server refuses numbers below 1024.
        vmNumberField(
          context,
          controller: _port,
          label: l10n.nvmetPortNumber,
          min: 1024,
        ),
      ],
    );
  }
}
