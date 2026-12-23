import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/protection.dart';
import '../../core/models/storage.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/glass.dart';
import '../../shared/formatting.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/viz_colors.dart';
import '../protection/protection_screen.dart';
import 'disks_screen.dart';
import 'pool_screen.dart';
import 'storage_helpers.dart';

/// Pools with health and usage, plus the way into disks.
class StorageTab extends StatefulWidget {
  const StorageTab({super.key, required this.session});

  final TrueNasSession session;

  @override
  State<StorageTab> createState() => _StorageTabState();
}

class _StorageTabState extends State<StorageTab> {
  List<PoolDetail>? _pools;
  Object? _error;

  /// For the summaries on the rows below the pools; null until known.
  List<Disk>? _disks;
  List<ProtectionTask>? _tasks;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final pools = await widget.session.storage.pools();
      if (!mounted) return;
      setState(() {
        _pools = pools;
        _error = null;
      });
      await _loadSummaries();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// A summary that cannot be read just keeps the row's description.
  Future<void> _loadSummaries() async {
    try {
      final disks = await widget.session.storage.disks();
      if (mounted) setState(() => _disks = disks);
    } catch (_) {}
    try {
      final tasks = await widget.session.protection.allTasks();
      if (mounted) {
        setState(() => _tasks = [for (final list in tasks.values) ...list]);
      }
    } catch (_) {}
  }

  String _diskSummary(AppLocalizations l10n) {
    final disks = _disks;
    if (disks == null || disks.isEmpty) return l10n.disksSubtitle;
    final temperatures = [for (final d in disks) ?d.temperature];
    return [
      l10n.storageDiskCount(disks.length),
      if (temperatures.isNotEmpty)
        l10n.storageHottest(temperatures.reduce(math.max).toStringAsFixed(0)),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasks = _tasks;
    final failed =
        tasks
            ?.where((t) => t.enabled && t.status == TaskStatus.failed)
            .length ??
        0;
    return AsyncBody<List<PoolDetail>>(
      value: _pools,
      error: _error,
      onRefresh: _load,
      builder: (pools) => ListView(
        padding: ChromeInsets.pad(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 24),
        ),
        children: [
          if (pools.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(l10n.poolsEmpty)),
            ),
          for (final pool in pools)
            _PoolCard(
              pool: pool,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PoolScreen(session: widget.session, poolId: pool.id),
                  ),
                );
                _load();
              },
            ),
          const SizedBox(height: 6),
          GroupedCard(
            children: [
              NavRow(
                icon: Icons.album_rounded,
                color: AppPalette.tileSlate,
                title: l10n.disksTitle,
                subtitle: _diskSummary(l10n),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DisksScreen(session: widget.session),
                    ),
                  );
                  await _loadSummaries();
                },
              ),
              NavRow(
                icon: Icons.shield_rounded,
                color: AppPalette.tileGreen,
                title: l10n.protectionTitle,
                subtitle: tasks == null || tasks.isEmpty
                    ? l10n.protectionSubtitle
                    : l10n.storageTaskCount(tasks.length),
                detail: failed == 0
                    ? null
                    : StatusPill(
                        label: l10n.storageTasksFailed(failed),
                        tone: StatusTone.critical,
                      ),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ProtectionScreen(session: widget.session),
                    ),
                  );
                  await _loadSummaries();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PoolCard extends StatelessWidget {
  const _PoolCard({required this.pool, required this.onTap});

  final PoolDetail pool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = VizColors.of(context);
    final scan = pool.scan;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              RingGauge(
                size: 76,
                stroke: 8,
                segments: [(pool.usedFraction, colors.series1)],
                child: AnimatedPercent(
                  pool.usedFraction * 100,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pool.name,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        StatusPill(
                          label: pool.status,
                          tone: zfsStatusTone(pool.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.poolUsage(
                        formatBytes(pool.allocated),
                        formatBytes(pool.size),
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      l10n.poolFree(formatBytes(pool.free)),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (scan != null && scan.running) ...[
                      const SizedBox(height: 8),
                      Text(
                        scan.function == 'RESILVER'
                            ? l10n.resilverRunning(
                                scan.percentage.toStringAsFixed(1),
                              )
                            : l10n.scrubRunning(
                                scan.percentage.toStringAsFixed(1),
                              ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}
