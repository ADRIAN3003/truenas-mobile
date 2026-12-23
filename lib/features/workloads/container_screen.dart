import 'package:flutter/material.dart';

import '../../core/api/containers_api.dart';
import '../../core/api/workloads_api.dart';
import '../../core/models/containers.dart';
import '../../core/models/workloads.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/formatting.dart';
import '../../shared/haptics.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/widgets.dart';
import '../sharing/sharing_widgets.dart';
import '../storage/storage_helpers.dart';
import 'action_grid.dart';
import 'container_device_screen.dart';
import 'container_edit_screen.dart';
import 'workload_widgets.dart';

typedef _Loaded = ({
  ContainerDetails? container,
  List<WorkloadAction> actions,
  bool canEdit,
  bool canDelete,
  List<ContainerDeviceType> addable,
});

/// One `container.*` container: state and actions, its settings, and its
/// devices, which can be added, changed and removed.
class ContainerScreen extends StatefulWidget {
  const ContainerScreen({
    super.key,
    required this.session,
    required this.container,
  });

  final TrueNasSession session;
  final LinuxContainer container;

  @override
  State<ContainerScreen> createState() => _ContainerScreenState();
}

class _ContainerScreenState extends State<ContainerScreen>
    with LoadState<ContainerScreen, _Loaded> {
  bool _busy = false;

  ContainersApi get _api => widget.session.containers;

  WorkloadsApi get _workloads => widget.session.workloads;

  @override
  Future<_Loaded> fetch() async {
    final (container, actions, canEdit, canDelete, addable) = await (
      _api.container(int.parse(widget.container.id)),
      _workloads.containerActions(),
      _api.canEdit(),
      _api.canDelete(),
      _api.addableDevices(),
    ).wait;
    // Deleted elsewhere.
    if (container == null && mounted) Navigator.pop(context);
    return (
      container: container,
      actions: actions,
      canEdit: canEdit,
      canDelete: canDelete,
      addable: addable,
    );
  }

  Future<void> _run(ContainerDetails c, WorkloadAction action) async {
    final ok = await runWorkloadAction(
      context,
      name: c.name,
      action: action,
      run: () => _workloads.containerAction(
        LinuxContainer.fromContainer(c.raw),
        action,
      ),
      onConfirmed: () => setState(() => _busy = true),
    );
    if (!mounted) return;
    if (ok || _busy) await load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _shell(ContainerDetails c) async {
    final options = await _workloads.containerShell(
      LinuxContainer.fromContainer(c.raw),
    );
    if (!mounted) return;
    await openShell(
      context,
      widget.session,
      options,
      c.name,
      fallbackCommands: WorkloadsApi.shellFallbacks,
    );
  }

  Future<void> _edit(ContainerDetails c) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) =>
            ContainerEditScreen(session: widget.session, container: c),
      ),
    );
    if (saved == true) await load();
  }

  Future<void> _delete(ContainerDetails c) async {
    final l10n = AppLocalizations.of(context);
    final recursive = ValueNotifier(false);
    final running = !c.isStopped;
    final confirmed = await confirmAction(
      context,
      title: l10n.vmDeleteTitle(c.name),
      body: running ? l10n.ctDeleteRunningBody : l10n.ctDeleteBody,
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.cancel,
      typeToConfirm: c.name,
      typeToConfirmHint: l10n.typeNameToConfirm(c.name),
      destructive: true,
      details: ValueListenableBuilder<bool>(
        valueListenable: recursive,
        builder: (context, value, _) => AppSwitchTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.ctDeleteRecursive),
          subtitle: Text(l10n.ctDeleteRecursiveHelp),
          value: value,
          onChanged: (v) => recursive.value = v,
        ),
      ),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final ok = await runWithFeedback(
      context,
      () => _api.delete(c.id, force: running, recursive: recursive.value),
      success: l10n.actionDeleted(c.name),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  Future<void> _addDevice(
    ContainerDetails c,
    List<ContainerDeviceType> addable,
  ) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showAppChoice<ContainerDeviceType>(
      context: context,
      title: l10n.vmDeviceAdd,
      // A bottom sheet overflows on a phone on its side.
      dialogOnAndroid: true,
      choices: [
        for (final t in addable)
          appChoice(
            t,
            containerDeviceLabel(l10n, t.value),
            leading: Icon(containerDeviceIcon(t.value)),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    await _openDevice(c, picked.$1);
  }

  Future<void> _openDevice(
    ContainerDetails c,
    ContainerDeviceType type, [
    ContainerDevice? device,
  ]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ContainerDeviceScreen(
          session: widget.session,
          containerId: c.id,
          type: type,
          device: device,
        ),
      ),
    );
    if (saved == true) await load();
  }

  Future<void> _removeDevice(ContainerDetails c, ContainerDevice device) async {
    final l10n = AppLocalizations.of(context);
    // The server refuses while it runs, in English only.
    if (!c.isStopped) {
      Haptics.warning();
      // Not queued behind an earlier message.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.ctDeviceStopFirst)));
      return;
    }
    final confirmed = await confirmAction(
      context,
      title: l10n.vmDeviceRemoveTitle(containerDeviceLabel(l10n, device.dtype)),
      body: l10n.ctDeviceRemoveBody,
      confirmLabel: l10n.vmDeviceRemove,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithFeedback(
      context,
      () => _api.deleteDevice(device.id),
      success: l10n.vmDeviceRemoved,
    );
    if (ok && mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loaded = data;
    final c = loaded?.container;
    return Scaffold(
      appBar: AppBar(
        title: Text(c?.name ?? widget.container.name),
        actions: [
          if (c != null && loaded!.canEdit)
            IconButton(
              tooltip: l10n.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: _busy ? null : () => _edit(c),
            ),
          if (c != null && loaded!.canDelete)
            IconButton(
              tooltip: l10n.actionDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : () => _delete(c),
            ),
        ],
      ),
      body: AsyncBody<_Loaded>(
        value: loaded,
        error: error,
        onRefresh: load,
        builder: (loaded) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (loaded.container case final c?) ...[
              _summary(context, c, loaded.actions),
              ..._settings(context, c),
              ..._devices(context, c, loaded.addable),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summary(
    BuildContext context,
    ContainerDetails c,
    List<WorkloadAction> actions,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconTile(
                  Icons.inventory_2_rounded,
                  AppPalette.tileTeal,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(c.name, style: theme.textTheme.titleMedium),
                      WorkloadStateLabel(state: c.state),
                    ],
                  ),
                ),
              ],
            ),
            if (c.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(c.description),
            ],
            const SizedBox(height: 12),
            if (_busy)
              const LinearProgressIndicator()
            else
              ActionGrid(
                buttons: [
                  for (final action in actionsFor(c.state, supported: actions))
                    OutlinedButton(
                      onPressed: () => _run(c, action),
                      child: Text(actionLabel(l10n, action)),
                    ),
                  if (c.state == WorkloadState.running)
                    OutlinedButton.icon(
                      onPressed: () => _shell(c),
                      icon: const Icon(Icons.terminal),
                      label: Text(l10n.shellTitle),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _settings(BuildContext context, ContainerDetails c) {
    final l10n = AppLocalizations.of(context);
    return [
      SectionHeader(l10n.vmSectionSettings),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              InfoRow(
                l10n.vmInfoMemory,
                c.memory == null
                    ? l10n.ctMemoryNone
                    : formatBytes(c.memory! * 1024 * 1024),
              ),
              InfoRow(l10n.ctCpuset, c.cpuset ?? l10n.ctCpusetAll),
              InfoRow(
                l10n.vmAutostartField,
                c.autostart ? l10n.commonYes : l10n.commonNo,
              ),
              InfoRow(
                l10n.ctClock,
                c.time == 'LOCAL' ? l10n.vmClockLocal : c.time,
              ),
              InfoRow(
                l10n.vmShutdownTimeout,
                l10n.vmSeconds(c.shutdownTimeout),
              ),
              InfoRow(l10n.ctIdmap, switch (c.idmap) {
                'DEFAULT' => l10n.ctIdmapDefault,
                'ISOLATED' => l10n.ctIdmapIsolated,
                _ => l10n.ctIdmapNone,
              }),
              InfoRow(l10n.vmDevicePool, c.dataset.split('/').first),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _devices(
    BuildContext context,
    ContainerDetails c,
    List<ContainerDeviceType> addable,
  ) {
    final l10n = AppLocalizations.of(context);
    final canEdit = addable.isNotEmpty;
    return [
      ...groupedSection(
        l10n.vmDevices,
        empty: l10n.vmDevicesEmpty,
        indent: 72,
        trailing: canEdit
            ? IconButton(
                tooltip: l10n.vmDeviceAdd,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _addDevice(c, addable),
              )
            : null,
        [
          for (final device in c.devices)
            ListTile(
              leading: IconTile(
                containerDeviceIcon(device.dtype),
                AppPalette.tileBlue,
                size: 40,
              ),
              title: Text(containerDeviceLabel(l10n, device.dtype)),
              subtitle: device.detail.isEmpty ? null : Text(device.detail),
              trailing: canEdit
                  ? AppPopupMenu<String>(
                      entries: [
                        if (device.type != null) menuEntry('edit', l10n.edit),
                        menuEntry(
                          'remove',
                          l10n.vmDeviceRemove,
                          destructive: true,
                        ),
                      ],
                      onSelected: (action) => action == 'edit'
                          ? _openDevice(c, device.type!, device)
                          : _removeDevice(c, device),
                    )
                  : null,
              onTap: canEdit && device.type != null
                  ? () => _openDevice(c, device.type!, device)
                  : null,
            ),
        ],
      ),
      if (!c.devices.any((d) => d.type == ContainerDeviceType.nic))
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            l10n.ctNoNetwork,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ];
  }
}
