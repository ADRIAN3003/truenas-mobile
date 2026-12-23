import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/connect_dialogs.dart';
import '../../shared/glass.dart';
import '../../shared/haptics.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../../shared/viz_colors.dart';

/// Runs [action], shows [success] or the error in a snackbar, and returns
/// whether it succeeded.
Future<bool> runWithFeedback(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    Haptics.confirm();
    if (success != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } catch (error) {
    Haptics.warning();
    messenger.showSnackBar(
      SnackBar(content: Text(describeConnectError(l10n, error))),
    );
    return false;
  }
}

/// Icon and colour for a ZFS status such as `ONLINE` or `DEGRADED`.
(IconData, Color) zfsStatusStyle(String status) => switch (status) {
  'ONLINE' => (Icons.check_circle, VizColors.good),
  'DEGRADED' => (Icons.warning_amber, VizColors.warning),
  _ => (Icons.error, VizColors.critical),
};

/// Status pill tone for a ZFS status.
StatusTone zfsStatusTone(String status) => switch (status) {
  'ONLINE' => StatusTone.good,
  'DEGRADED' => StatusTone.warning,
  _ => StatusTone.critical,
};

/// A loading / error / content switch with pull to refresh.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.error,
    required this.onRefresh,
    required this.builder,
  });

  final T? value;
  final Object? error;
  final Future<void> Function() onRefresh;
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    if (value != null) {
      return AppRefreshIndicator(
        edgeOffset: ChromeInsets.of(context).top,
        onRefresh: onRefresh,
        child: ReadableWidth(child: builder(value)),
      );
    }
    if (error != null) {
      return LoadErrorView(error: error!, onRetry: onRefresh);
    }
    return const Center(child: CircularProgressIndicator.adaptive());
  }
}

/// Why a screen could not load, with a button to try again.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              describeConnectError(l10n, error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}

/// A label/value row used in detail cards.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelText = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final valueStyle = theme.textTheme.bodyMedium;
    // Stacked at large text, where half a line breaks words in two.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: stacked
          ? SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  labelText,
                  Text(value, style: valueStyle),
                ],
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: labelText),
                const SizedBox(width: 16),
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: valueStyle,
                  ),
                ),
              ],
            ),
    );
  }
}
