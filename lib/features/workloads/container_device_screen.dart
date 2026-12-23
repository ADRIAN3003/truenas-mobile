import 'package:flutter/material.dart';

import '../../core/api/containers_api.dart';
import '../../core/models/containers.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/ui.dart';
import '../sharing/sharing_widgets.dart';
import '../storage/storage_helpers.dart';
import 'vm_form_fields.dart';

/// The localized name of a device kind. Kinds the app doesn't know by name
/// show the server's own word.
String containerDeviceLabel(AppLocalizations l10n, String dtype) =>
    switch (ContainerDeviceType.parse(dtype)) {
      ContainerDeviceType.nic => l10n.vmDeviceNic,
      ContainerDeviceType.filesystem => l10n.ctDeviceFilesystem,
      ContainerDeviceType.gpu => l10n.ctDeviceGpu,
      ContainerDeviceType.usb => l10n.vmDeviceUsb,
      null => dtype,
    };

IconData containerDeviceIcon(String dtype) =>
    switch (ContainerDeviceType.parse(dtype)) {
      ContainerDeviceType.nic => Icons.lan_outlined,
      ContainerDeviceType.filesystem => Icons.folder_outlined,
      ContainerDeviceType.gpu => Icons.developer_board_outlined,
      ContainerDeviceType.usb => Icons.usb_rounded,
      null => Icons.extension_outlined,
    };

typedef _Options = ({NicChoices nics, Map<String, String> choices});

/// Adds a [type] device to a container, or edits [device]. Pops `true` once
/// the server has taken it.
class ContainerDeviceScreen extends StatefulWidget {
  const ContainerDeviceScreen({
    super.key,
    required this.session,
    required this.containerId,
    required this.type,
    this.device,
  });

  final TrueNasSession session;
  final int containerId;
  final ContainerDeviceType type;
  final ContainerDevice? device;

  @override
  State<ContainerDeviceScreen> createState() => _ContainerDeviceScreenState();
}

class _ContainerDeviceScreenState extends State<ContainerDeviceScreen>
    with LoadState<ContainerDeviceScreen, _Options> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late final Map<String, dynamic> _attrs = {...?widget.device?.attributes};

  String _text(String key) => (_attrs[key] ?? '').toString();

  late final _source = TextEditingController(text: _text('source'));
  late final _target = TextEditingController(text: _text('target'));
  late final _mac = TextEditingController(text: _text('mac'));
  late String _nicType = _attrs['type']?.toString() ?? 'VIRTIO';
  late String? _attach = _attrs['nic_attach'] as String?;

  /// The GPU's PCI address or the USB device's name.
  late String? _picked = switch (widget.type) {
    ContainerDeviceType.gpu => _attrs['pci_address'] as String?,
    ContainerDeviceType.usb => _attrs['device'] as String?,
    _ => null,
  };

  ContainersApi get _api => widget.session.containers;

  bool get _creating => widget.device == null;

  @override
  Future<_Options> fetch() async {
    const noNics = (bridges: <String>[], macvlans: <String>[]);
    switch (widget.type) {
      case ContainerDeviceType.nic:
        return (nics: await _api.nicChoices(), choices: <String, String>{});
      case ContainerDeviceType.gpu:
        final gpus = await _api.gpuChoices();
        _picked ??= gpus.keys.firstOrNull;
        return (
          nics: noNics,
          choices: {
            for (final MapEntry(:key, :value) in gpus.entries)
              key: '$value · $key',
          },
        );
      case ContainerDeviceType.usb:
        final usb = await _api.usbChoices();
        // A device chosen by its ids in the web UI stays as it is.
        if (_creating) _picked ??= usb.keys.firstOrNull;
        return (nics: noNics, choices: usb);
      case ContainerDeviceType.filesystem:
        return (nics: noNics, choices: <String, String>{});
    }
  }

  @override
  void dispose() {
    _source.dispose();
    _target.dispose();
    _mac.dispose();
    super.dispose();
  }

  /// What the device had, with the edited fields on top. Null when there is
  /// nothing to choose.
  Map<String, dynamic>? _collect(_Options options) {
    final a = <String, dynamic>{..._attrs, 'dtype': widget.type.value};
    switch (widget.type) {
      case ContainerDeviceType.nic:
        final mac = _mac.text.trim();
        a
          ..['type'] = _nicType
          ..['nic_attach'] = _attach
          // Null makes the server pick a random address.
          ..['mac'] = mac.isEmpty ? null : mac;
        // The server refuses this one on a bridge, which is also where an
        // adapter goes when its attachment is cleared.
        final toBridge = _attach == null
            ? _attrs['nic_attach'] != null
            : options.nics.bridges.contains(_attach);
        if (toBridge && a['trust_guest_rx_filters'] == true) {
          a['trust_guest_rx_filters'] = false;
        }
      case ContainerDeviceType.filesystem:
        a
          ..['source'] = _source.text.trim()
          ..['target'] = _target.text.trim();
      case ContainerDeviceType.gpu:
        final address = _picked;
        final label = options.choices[address];
        if (address == null) return null;
        a['pci_address'] = address;
        // An address no longer listed keeps the vendor it had.
        if (label != null) a['gpu_type'] = label.split(' · ').first;
      case ContainerDeviceType.usb:
        if (_picked == null) return _creating ? null : a;
        if (_picked != _attrs['device']) {
          a
            ..['device'] = _picked
            ..['usb'] = null;
        }
    }
    return a;
  }

  Future<void> _save(_Options options) async {
    if (!_formKey.currentState!.validate()) return;
    final attributes = _collect(options);
    if (attributes == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    final ok = await runWithFeedback(
      context,
      () => _creating
          ? _api.createDevice(widget.containerId, attributes)
          : _api.updateDevice(widget.device!.id, attributes),
      success: l10n.vmDeviceSaved,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  /// A GPU or USB device with none to choose.
  bool _nothingToPick(_Options options) =>
      (widget.type == ContainerDeviceType.gpu ||
          widget.type == ContainerDeviceType.usb) &&
      _creating &&
      options.choices.isEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = containerDeviceLabel(l10n, widget.type.value);
    final options = data;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _creating
              ? l10n.vmDeviceAddTitle(label)
              : l10n.vmDeviceEditTitle(label),
        ),
        actions: [
          TextButton(
            onPressed: options == null || _saving || _nothingToPick(options)
                ? null
                : () => _save(options),
            child: Text(l10n.save),
          ),
        ],
      ),
      body: AsyncBody<_Options>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (options) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (_saving) const LinearProgressIndicator(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.ctEditNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (_nothingToPick(options))
                EmptyCard(
                  widget.type == ContainerDeviceType.gpu
                      ? l10n.ctNoGpu
                      : l10n.ctNoUsb,
                )
              else
                Column(spacing: 12, children: _fields(context, options)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(BuildContext context, _Options options) {
    final l10n = AppLocalizations.of(context);
    final attached = _attrs['nic_attach'];
    return switch (widget.type) {
      ContainerDeviceType.nic => [
        vmChoiceField(
          label: l10n.vmNicAttach,
          value: _attach,
          options: {
            for (final name in [
              ...options.nics.bridges,
              ...options.nics.macvlans,
            ])
              name: name,
          },
          // An adapter saved without one is a macvlan and stays one.
          noneLabel: !_creating && attached == null
              ? l10n.ctNicDefaultRoute
              : l10n.ctNicDefaultBridge,
          onChanged: (v) => setState(() => _attach = v),
        ),
        vmChoiceField(
          label: l10n.vmNicType,
          value: _nicType,
          options: const {'VIRTIO': 'VirtIO', 'E1000': 'Intel e82545 (E1000)'},
          onChanged: (v) => setState(() => _nicType = v ?? 'VIRTIO'),
        ),
        vmTextField(
          context,
          controller: _mac,
          label: l10n.vmMac,
          helper: l10n.vmMacHelp,
          required: false,
        ),
      ],
      ContainerDeviceType.filesystem => [
        TextFormField(
          controller: _source,
          autocorrect: false,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: l10n.ctFsSource,
            helperText: l10n.ctFsSourceHelp,
            helperMaxLines: 3,
          ),
          validator: (v) => (v ?? '').trim().startsWith('/mnt/')
              ? null
              : l10n.ctFsSourceInvalid,
        ),
        TextFormField(
          controller: _target,
          autocorrect: false,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: l10n.ctFsTarget,
            helperText: l10n.ctFsTargetHelp,
            helperMaxLines: 3,
          ),
          validator: (v) =>
              (v ?? '').trim().startsWith('/') ? null : l10n.ctFsTargetInvalid,
        ),
      ],
      ContainerDeviceType.gpu || ContainerDeviceType.usb => [
        vmChoiceField(
          label: widget.type == ContainerDeviceType.gpu
              ? l10n.ctDeviceGpu
              : l10n.vmDeviceUsb,
          value: _picked,
          options: options.choices,
          onChanged: (v) => setState(() => _picked = v),
        ),
      ],
    };
  }
}
