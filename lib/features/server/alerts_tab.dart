import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/alert.dart';
import '../../core/notifications/background_alerts.dart';
import '../../core/settings/settings_provider.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/dialogs.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/widgets.dart';
import '../../shared/connect_dialogs.dart';
import '../../shared/viz_colors.dart';
import '../storage/storage_helpers.dart';

/// Active and dismissed alerts, updated live.
class AlertsTab extends ConsumerStatefulWidget {
  const AlertsTab({super.key, required this.session});

  final TrueNasSession session;

  @override
  ConsumerState<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends ConsumerState<AlertsTab> {
  List<TrueNasAlert>? _alerts;
  Object? _error;
  StreamSubscription<Object?>? _changes;

  /// Alerts swiped away while the server is still being told: a swiped row
  /// has to leave the list at once.
  final _swiped = <String>{};

  @override
  void initState() {
    super.initState();
    _changes = widget.session.alertChanges().listen(
      (_) => _load(),
      onError: (_) {},
    );
    _load();
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final alerts = await widget.session.alerts();
      alerts.sort((a, b) {
        final bySeverity = b.level.index.compareTo(a.level.index);
        if (bySeverity != 0) return bySeverity;
        return (b.time ?? DateTime(0)).compareTo(a.time ?? DateTime(0));
      });
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// The Undo of a snackbar can run after this screen is gone, so it passes
  /// the [messenger] and [l10n] it captured while there was a context.
  Future<void> _toggle(
    TrueNasAlert alert, {
    ScaffoldMessengerState? messenger,
    AppLocalizations? l10n,
  }) async {
    messenger ??= ScaffoldMessenger.of(context);
    l10n ??= AppLocalizations.of(context);
    try {
      if (alert.dismissed) {
        await widget.session.restoreAlert(alert.id);
      } else {
        await widget.session.dismissAlert(alert.id);
      }
      if (mounted) await _load();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeConnectError(l10n, error))),
      );
    }
  }

  /// Dismisses or restores an alert the user swiped, with a way back.
  Future<void> _swipe(TrueNasAlert alert) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _swiped.add(alert.id));
    // The row must be gone from the tree before a quick failure brings it back.
    await WidgetsBinding.instance.endOfFrame;
    await _toggle(alert, messenger: messenger, l10n: l10n);
    if (!mounted) return;
    setState(() => _swiped.remove(alert.id));
    final now = _alerts?.where((a) => a.id == alert.id).firstOrNull;
    // Still where it was: the server refused, and _toggle said why.
    if (now == null || now.dismissed == alert.dismissed) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            now.dismissed ? l10n.alertWasDismissed : l10n.alertWasRestored,
          ),
          // Flutter keeps a snackbar with an action up until told otherwise.
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _toggle(now, messenger: messenger, l10n: l10n),
          ),
        ),
      );
  }

  /// Stops (or brings back) notifications for the kind of [alert].
  Future<void> _toggleMute(TrueNasAlert alert) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final label = AlertKind(alert.klass).label;
    final mute = !ref
        .read(settingsProvider)
        .mutedAlertKinds
        .contains(alert.klass);
    await ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(
            mutedAlertKinds: {
              for (final id in s.mutedAlertKinds)
                if (id != alert.klass) id,
              if (mute) alert.klass,
            },
          ),
        );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          mute ? l10n.alertKindMuted(label) : l10n.alertKindUnmuted(label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canMute = ref.watch(alertNotificationServiceProvider).isSupported;
    final muted = ref.watch(settingsProvider.select((s) => s.mutedAlertKinds));
    final alerts = _alerts;
    if (alerts == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator.adaptive())
          : LoadErrorView(error: _error!, onRetry: _load);
    }
    final shown = alerts.where((a) => !_swiped.contains(a.id));
    final active = shown.where((a) => !a.dismissed).toList();
    final dismissed = shown.where((a) => a.dismissed).toList();
    Widget row(TrueNasAlert alert) => _Swipeable(
      key: ValueKey('${alert.id}/${alert.dismissed}'),
      alert: alert,
      onSwiped: _swipe,
      child: _AlertTile(
        alert,
        onToggle: _toggle,
        onToggleMute: canMute ? _toggleMute : null,
        muted: muted.contains(alert.klass),
      ),
    );
    return ReadableWidth(
      child: AppRefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            ...groupedSection(l10n.alertsActive, indent: 72, [
              if (active.isEmpty)
                ListTile(
                  leading: SoftIcon(
                    Icons.check_circle_rounded,
                    AppPalette.of(context).good,
                  ),
                  title: Text(l10n.alertsNone),
                ),
              for (final alert in active) row(alert),
            ]),
            ...groupedSection(l10n.alertsDismissed, indent: 72, [
              for (final alert in dismissed) row(alert),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Swiping a row to the left dismisses it (or restores a dismissed one). The
/// menu does the same for those who do not swipe.
class _Swipeable extends StatelessWidget {
  const _Swipeable({
    super.key,
    required this.alert,
    required this.onSwiped,
    required this.child,
  });

  final TrueNasAlert alert;
  final ValueChanged<TrueNasAlert> onSwiped;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(alert.id),
      // Right swipes stay free for the back gesture.
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onSwiped(alert),
      background: ColoredBox(
        color: scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.only(right: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                alert.dismissed ? Icons.undo_rounded : Icons.check_rounded,
                color: scheme.onPrimaryContainer,
              ),
              const SizedBox(width: 8),
              Text(
                alert.dismissed ? l10n.alertRestore : l10n.alertDismiss,
                style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Longest message shown before it is folded behind "Show more".
const _collapsedLines = 3;

/// One alert: the message gets the whole row width (only a small "more" menu
/// sits beside it), long ones fold to a few lines and open on tap.
class _AlertTile extends StatefulWidget {
  const _AlertTile(
    this.alert, {
    required this.onToggle,
    required this.onToggleMute,
    required this.muted,
  });

  final TrueNasAlert alert;
  final ValueChanged<TrueNasAlert> onToggle;

  /// Stops or brings back notifications for this kind of alert; null where
  /// the phone shows no alert notifications.
  final ValueChanged<TrueNasAlert>? onToggleMute;

  /// Whether notifications for this kind of alert are off.
  final bool muted;

  @override
  State<_AlertTile> createState() => _AlertTileState();
}

enum _AlertAction { toggle, mute }

class _AlertTileState extends State<_AlertTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final (icon, color, label) = switch (alert.level.severity) {
      AlertSeverity.critical => (
        Icons.error,
        VizColors.critical,
        l10n.levelCritical,
      ),
      AlertSeverity.warning => (
        Icons.warning_amber,
        VizColors.warning,
        l10n.levelWarning,
      ),
      AlertSeverity.info => (
        Icons.info_outline,
        theme.colorScheme.onSurfaceVariant,
        l10n.levelInfo,
      ),
    };
    final time = alert.time;
    final meta = [
      label,
      if (time != null) DateFormat.yMMMd(locale).add_jm().format(time),
    ].join(' · ');
    final messageStyle = theme.textTheme.bodyLarge ?? const TextStyle();
    final message = alert.plainMessage;
    final canMute = widget.onToggleMute != null && alert.klass.isNotEmpty;
    return Opacity(
      opacity: alert.dismissed ? 0.6 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SoftIcon(
              icon,
              statusColors(context, color).$1,
              semanticLabel: label,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final painter = TextPainter(
                    text: TextSpan(text: message, style: messageStyle),
                    maxLines: _collapsedLines,
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(maxWidth: box.maxWidth);
                  final folds = painter.didExceedMaxLines;
                  painter.dispose();
                  return InkWell(
                    onTap: folds
                        ? () => setState(() => _expanded = !_expanded)
                        : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message,
                          style: messageStyle,
                          maxLines: _expanded ? null : _collapsedLines,
                          overflow: _expanded ? null : TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (folds)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _expanded
                                  ? l10n.alertShowLess
                                  : l10n.alertShowMore,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            AppPopupMenu<_AlertAction>(
              entries: [
                menuEntry(
                  _AlertAction.toggle,
                  alert.dismissed ? l10n.alertRestore : l10n.alertDismiss,
                ),
                if (canMute)
                  menuEntry(
                    _AlertAction.mute,
                    widget.muted ? l10n.alertUnmuteKind : l10n.alertMuteKind,
                  ),
              ],
              onSelected: (action) => switch (action) {
                _AlertAction.toggle => widget.onToggle(alert),
                _AlertAction.mute => widget.onToggleMute!(alert),
              },
            ),
          ],
        ),
      ),
    );
  }
}
