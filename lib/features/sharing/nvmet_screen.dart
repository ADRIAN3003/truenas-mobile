import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/sharing.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/viz_colors.dart';
import '../../shared/widgets.dart';
import '../storage/storage_helpers.dart';
import 'block_shares_screen.dart';
import 'nvmet_dialogs.dart';
import 'sharing_widgets.dart';

typedef _NvmetData = (NvmetConfig, ServiceEntry?);

/// What both NVMe-oF screens load and do.
mixin _NvmetState<W extends StatefulWidget> on LoadState<W, _NvmetData> {
  TrueNasSession get session;

  @override
  Future<_NvmetData> fetch() async {
    final (config, services) = await (
      session.sharing.nvmetConfig(),
      session.sharing.services(),
    ).wait;
    return (config, services.where((s) => s.service == 'nvmet').firstOrNull);
  }

  /// Runs a change, then reloads whether it worked or not: a new port or
  /// host may exist even though attaching it failed.
  Future<bool> run(Future<void> Function() action, {String? success}) async {
    final ok = await runWithFeedback(context, action, success: success);
    if (mounted) await load();
    return ok;
  }

  Widget? stoppedBanner(ServiceEntry? service) =>
      service == null || service.running
      ? null
      : ServiceStoppedBanner(
          service: service,
          onStart: () async {
            await startService(context, session, service);
            await load();
          },
        );
}

/// NVMe-oF subsystems (25.10 and newer).
class NvmetScreen extends StatefulWidget {
  const NvmetScreen({super.key, required this.session});

  final TrueNasSession session;

  @override
  State<NvmetScreen> createState() => _NvmetScreenState();
}

class _NvmetScreenState extends State<NvmetScreen>
    with LoadState<NvmetScreen, _NvmetData>, _NvmetState<NvmetScreen> {
  @override
  TrueNasSession get session => widget.session;

  Future<void> _open(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NvmetSubsystemScreen(session: session, id: id),
      ),
    );
    if (mounted) await load();
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    final name = await showAppDialog<String>(
      context: context,
      builder: (_) => NvmetTextDialog(
        title: l10n.nvmetAddSubsystem,
        label: l10n.nvmetName,
        action: l10n.create,
      ),
    );
    if (name == null || !mounted) return;
    int? id;
    await run(() async {
      id = await session.sharing.createNvmetSubsystem(name);
    });
    // On to the storage, port and hosts it still needs.
    if (id case final id? when mounted) await _open(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canCreate = data?.$1.can('subsys.create') ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.nvmetTitle)),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: Text(l10n.nvmetAddSubsystem),
            )
          : null,
      body: AsyncBody<_NvmetData>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (data) {
          final (config, service) = data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              if (!canCreate) const ViewOnlyNote(),
              if (config.subsystems.isNotEmpty) ?stoppedBanner(service),
              if (config.subsystems.isEmpty) EmptyCard(l10n.nvmetEmpty),
              if (config.subsystems.isNotEmpty)
                GroupedCard(
                  indent: 72,
                  children: [
                    for (final subsystem in config.subsystems)
                      ListTile(
                        leading: const IconTile(
                          Icons.memory_rounded,
                          AppPalette.tileOrange,
                          size: 40,
                        ),
                        title: Text(subsystem.name),
                        subtitle: Text(_summary(l10n, config, subsystem)),
                        trailing: const Chevron(),
                        onTap: () => _open(subsystem.id),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  String _summary(
    AppLocalizations l10n,
    NvmetConfig config,
    NvmetSubsystem subsystem,
  ) {
    final disks = config.namespaces
        .where((n) => n.subsystemId == subsystem.id)
        .length;
    final ports = config.portLinks
        .where((l) => l.subsystemId == subsystem.id)
        .length;
    final counts = [
      if (config.can('namespace.query')) l10n.storageDiskCount(disks),
      if (config.can('port_subsys.query')) l10n.nvmetPortCount(ports),
    ].join(' · ');
    return [
      if (counts.isNotEmpty) counts,
      subsystem.allowAnyHost ? l10n.nvmetAnyHost : l10n.nvmetAllowedHosts,
    ].join('\n');
  }
}

enum _SubsystemAction { rename, delete }

/// One subsystem: what it shares, where it listens and who may connect.
class NvmetSubsystemScreen extends StatefulWidget {
  const NvmetSubsystemScreen({
    super.key,
    required this.session,
    required this.id,
  });

  final TrueNasSession session;
  final int id;

  @override
  State<NvmetSubsystemScreen> createState() => _NvmetSubsystemScreenState();
}

class _NvmetSubsystemScreenState extends State<NvmetSubsystemScreen>
    with
        LoadState<NvmetSubsystemScreen, _NvmetData>,
        _NvmetState<NvmetSubsystemScreen> {
  @override
  TrueNasSession get session => widget.session;

  int get _id => widget.id;

  Future<bool> _confirmRemove(String name, String body) {
    final l10n = AppLocalizations.of(context);
    return confirmAction(
      context,
      title: l10n.nvmetRemoveTitle(name),
      body: body,
      confirmLabel: l10n.nvmetRemove,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
  }

  Future<void> _onAction(
    _SubsystemAction action,
    NvmetSubsystem subsystem,
  ) async {
    final l10n = AppLocalizations.of(context);
    switch (action) {
      case _SubsystemAction.rename:
        final name = await showAppDialog<String>(
          context: context,
          builder: (_) => NvmetTextDialog(
            title: l10n.nvmetRename,
            label: l10n.nvmetName,
            action: l10n.save,
            initial: subsystem.name,
          ),
        );
        if (name == null || name == subsystem.name || !mounted) return;
        await run(
          () => session.sharing.updateNvmetSubsystem(_id, {'name': name}),
        );
      case _SubsystemAction.delete:
        final confirmed = await confirmAction(
          context,
          title: l10n.nvmetDeleteTitle(subsystem.name),
          body: l10n.nvmetDeleteBody,
          confirmLabel: l10n.delete,
          cancelLabel: l10n.cancel,
          destructive: true,
        );
        if (!confirmed || !mounted) return;
        final ok = await runWithFeedback(
          context,
          () => session.sharing.deleteNvmetSubsystem(_id),
          success: l10n.nvmetDeleted,
        );
        if (ok && mounted) Navigator.pop(context);
    }
  }

  Future<void> _addStorage() async {
    Map<String, String>? zvols;
    var folders = const <String>[];
    final loaded = await runWithFeedback(context, () async {
      zvols = await session.sharing.nvmetZvolChoices();
      folders = await shareablePaths(session);
    });
    if (!loaded || !mounted) return;
    final request = await showAppDialog<NewNvmetNamespace>(
      context: context,
      builder: (_) => NvmetNamespaceDialog(zvols: zvols, folders: folders),
    );
    if (request == null || !mounted) return;
    await run(
      () => session.sharing.addNvmetNamespace(
        _id,
        zvol: request.zvol,
        path: request.path,
        fileSize: request.fileSize,
      ),
    );
  }

  Future<void> _removeStorage(NvmetNamespace namespace) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmRemove(namespace.name, l10n.nvmetRemoveStorageBody)) {
      return;
    }
    if (!mounted) return;
    await run(() => session.sharing.removeNvmetNamespace(namespace.id));
  }

  /// Offers [existing] items and, with [canCreate], a new one, asking only
  /// when there is something to choose. Null when dismissed.
  Future<(T?,)?> _pick<T>(
    List<T> existing,
    String Function(T) label, {
    required String newLabel,
    required bool canCreate,
    required String title,
  }) async {
    if (existing.isEmpty) return canCreate ? (null,) : null;
    return showAppChoice<T?>(
      context: context,
      title: title,
      // Scrolls, so a long list fits a phone on its side.
      dialogOnAndroid: true,
      choices: [
        for (final item in existing) appChoice<T?>(item, label(item)),
        if (canCreate) appChoice<T?>(null, newLabel),
      ],
    );
  }

  Future<void> _addPort(NvmetConfig config, List<NvmetPort> unused) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _pick<NvmetPort>(
      unused,
      (p) => p.label,
      newLabel: l10n.nvmetNewPort,
      canCreate: config.can('port.create'),
      title: l10n.nvmetAddPort,
    );
    if (picked == null || !mounted) return;
    if (picked.$1 case final port?) {
      await run(() => session.sharing.addNvmetPort(_id, port.id));
      return;
    }
    var addresses = const <String, String>{};
    if (config.can('port.transport_address_choices')) {
      final loaded = await runWithFeedback(context, () async {
        addresses = await session.sharing.nvmetPortAddresses();
      });
      if (!loaded || !mounted) return;
    }
    final request = await showAppDialog<NewNvmetPort>(
      context: context,
      builder: (_) => NvmetPortDialog(addresses: addresses),
    );
    if (request == null || !mounted) return;
    await run(() async {
      final port = await session.sharing.createNvmetPort(
        request.address,
        request.port,
      );
      await session.sharing.addNvmetPort(_id, port);
    });
  }

  Future<void> _removePort(NvmetLink link, NvmetPort port) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmRemove(port.label, l10n.nvmetRemovePortBody)) return;
    if (!mounted) return;
    await run(() => session.sharing.removeNvmetPort(link.id));
  }

  Future<void> _addHost(NvmetConfig config, List<NvmetHost> others) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _pick<NvmetHost>(
      others,
      (h) => h.nqn,
      newLabel: l10n.nvmetNewHost,
      canCreate: config.can('host.create'),
      title: l10n.nvmetAddHost,
    );
    if (picked == null || !mounted) return;
    if (picked.$1 case final host?) {
      await run(() => session.sharing.addNvmetHost(_id, host.id));
      return;
    }
    final nqn = await showAppDialog<String>(
      context: context,
      builder: (_) => NvmetTextDialog(
        title: l10n.nvmetAddHost,
        label: l10n.nvmetHostNqn,
        action: l10n.create,
        helper: l10n.nvmetHostNqnHelp,
      ),
    );
    if (nqn == null || !mounted) return;
    await run(() async {
      final host = await session.sharing.createNvmetHost(nqn);
      await session.sharing.addNvmetHost(_id, host);
    });
  }

  Future<void> _removeHost(NvmetLink link, String nqn) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmRemove(nqn, l10n.nvmetRemoveHostBody)) return;
    if (!mounted) return;
    await run(() => session.sharing.removeNvmetHost(link.id));
  }

  Future<void> _setAllowAny(bool allow) async {
    final l10n = AppLocalizations.of(context);
    // Opening the disks to the whole network is not a one-tap change.
    if (allow &&
        !await confirmAction(
          context,
          title: l10n.nvmetAllowAnyTitle,
          body: l10n.nvmetAllowAnyBody,
          confirmLabel: l10n.nvmetAllowAny,
          cancelLabel: l10n.cancel,
          destructive: true,
        )) {
      return;
    }
    if (!mounted) return;
    await run(
      () =>
          session.sharing.updateNvmetSubsystem(_id, {'allow_any_host': allow}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final config = data?.$1;
    final subsystem = config?.subsystems.where((s) => s.id == _id).firstOrNull;
    final actions = [
      if (config?.can('subsys.update') ?? false)
        menuEntry(_SubsystemAction.rename, l10n.nvmetRename),
      if (config?.can('subsys.delete') ?? false)
        menuEntry(
          _SubsystemAction.delete,
          l10n.nvmetDeleteSubsystem,
          destructive: true,
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(subsystem?.name ?? ''),
        actions: [
          if (subsystem != null && actions.isNotEmpty)
            AppPopupMenu<_SubsystemAction>(
              entries: actions,
              onSelected: (action) => _onAction(action, subsystem),
            ),
        ],
      ),
      body: AsyncBody<_NvmetData>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (data) {
          final (config, service) = data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (subsystem == null)
                EmptyCard(l10n.nvmetEmpty)
              else ...[
                ?stoppedBanner(service),
                if (subsystem.nqn case final nqn?) _nqnCard(l10n, nqn),
                if (config.can('namespace.query')) ..._storage(l10n, config),
                if (config.can('port_subsys.query') && config.can('port.query'))
                  ..._ports(l10n, config),
                ..._access(l10n, config, subsystem),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _nqnCard(AppLocalizations l10n, String nqn) => Card(
    child: ListTile(
      title: Text(l10n.nvmetNqn),
      subtitle: Text(nqn),
      trailing: IconButton(
        icon: const Icon(Icons.copy_rounded),
        tooltip: l10n.copy,
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: nqn));
          messenger.showSnackBar(SnackBar(content: Text(l10n.copied)));
        },
      ),
    ),
  );

  Widget? _addButton(bool show, String tooltip, VoidCallback onPressed) => show
      ? IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: tooltip,
          onPressed: onPressed,
        )
      : null;

  Widget? _removeButton(bool show, VoidCallback onPressed) => show
      ? IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: AppLocalizations.of(context).nvmetRemove,
          onPressed: onPressed,
        )
      : null;

  List<Widget> _storage(AppLocalizations l10n, NvmetConfig config) {
    final namespaces = [
      for (final n in config.namespaces)
        if (n.subsystemId == _id) n,
    ];
    return [
      ...groupedSection(
        l10n.nvmetStorage,
        indent: 72,
        trailing: _addButton(
          config.can('namespace.create'),
          l10n.nvmetAddStorage,
          _addStorage,
        ),
        empty: l10n.nvmetNoStorage,
        [
          for (final namespace in namespaces)
            DetailRow(
              leading: IconTile(
                namespace.isZvol
                    ? Icons.storage_rounded
                    : Icons.insert_drive_file_rounded,
                AppPalette.tileSlate,
                size: 40,
              ),
              title: namespace.name,
              details: [
                Text(namespace.source),
                if (!namespace.enabled) Text(l10n.shareDisabled),
                if (namespace.locked)
                  StatusLabel(
                    icon: Icons.lock,
                    color: VizColors.warning,
                    label: l10n.shareLocked,
                  ),
              ],
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: l10n.shareEnabled,
                    child: AppSwitch(
                      value: namespace.enabled,
                      onChanged: config.can('namespace.update')
                          ? (v) => run(
                              () => session.sharing.setNvmetNamespaceEnabled(
                                namespace.id,
                                v,
                              ),
                            )
                          : null,
                    ),
                  ),
                  ?_removeButton(
                    config.can('namespace.delete'),
                    () => _removeStorage(namespace),
                  ),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _ports(AppLocalizations l10n, NvmetConfig config) {
    final links = {
      for (final link in config.portLinks)
        if (link.subsystemId == _id) link.otherId: link,
    };
    final unused = [
      for (final port in config.ports)
        if (!links.containsKey(port.id)) port,
    ];
    final canAdd =
        config.can('port_subsys.create') &&
        (unused.isNotEmpty || config.can('port.create'));
    return groupedSection(
      l10n.nvmetPorts,
      indent: 72,
      trailing: _addButton(
        canAdd,
        l10n.nvmetAddPort,
        () => _addPort(config, unused),
      ),
      empty: l10n.nvmetNoPorts,
      [
        for (final port in config.ports)
          if (links[port.id] case final link?)
            ListTile(
              leading: const IconTile(
                Icons.lan_rounded,
                AppPalette.tileTeal,
                size: 40,
              ),
              title: Text(port.label),
              subtitle: port.enabled ? null : Text(l10n.shareDisabled),
              trailing: _removeButton(
                config.can('port_subsys.delete'),
                () => _removePort(link, port),
              ),
            ),
      ],
    );
  }

  List<Widget> _access(
    AppLocalizations l10n,
    NvmetConfig config,
    NvmetSubsystem subsystem,
  ) {
    final anyHost = subsystem.allowAnyHost;
    final links = {
      for (final link in config.hostLinks)
        if (link.subsystemId == _id) link.otherId: link,
    };
    final others = [
      for (final host in config.hosts)
        if (!links.containsKey(host.id)) host,
    ];
    final showHosts = !anyHost && config.can('host_subsys.query');
    final canAdd =
        showHosts &&
        config.can('host_subsys.create') &&
        (others.isNotEmpty || config.can('host.create'));
    final allowed = [
      for (final host in config.hosts)
        if (links[host.id] case final link?) (host, link),
    ];
    return [
      ...groupedSection(
        l10n.nvmetAccess,
        indent: 72,
        trailing: _addButton(
          canAdd,
          l10n.nvmetAddHost,
          () => _addHost(config, others),
        ),
        [
          AppSwitchTile(
            title: Text(l10n.nvmetAllowAny),
            subtitle: Text(
              anyHost ? l10n.nvmetAnyHost : l10n.nvmetAllowedHosts,
            ),
            value: anyHost,
            onChanged: config.can('subsys.update') ? _setAllowAny : null,
          ),
          if (showHosts)
            for (final (host, link) in allowed)
              ListTile(
                leading: const IconTile(
                  Icons.computer_rounded,
                  AppPalette.tileSlate,
                  size: 40,
                ),
                title: Text(host.nqn),
                trailing: _removeButton(
                  config.can('host_subsys.delete'),
                  () => _removeHost(link, host.nqn),
                ),
              ),
        ],
      ),
      if (showHosts && allowed.isEmpty) ...[
        const SizedBox(height: 8),
        EmptyCard(l10n.nvmetNoHosts),
      ],
    ];
  }
}
