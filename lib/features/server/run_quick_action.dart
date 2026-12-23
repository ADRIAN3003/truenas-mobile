import 'package:flutter/material.dart';

import '../../core/api/workloads_api.dart';
import '../../core/models/protection.dart';
import '../../core/quick_actions/quick_actions.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets.dart';
import '../storage/storage_helpers.dart';
import '../workloads/workload_widgets.dart';

/// Does what a home screen shortcut says on the open server, asking first
/// where the same action in the app would (stop, restart). Like those, it
/// only starts the work and tells how it went in a snackbar.
///
/// With [appLock] on it also asks before a start or a sync: the question waits
/// behind the lock screen, so nothing is sent before the phone is unlocked.
Future<void> runQuickAction(
  BuildContext context,
  TrueNasSession session,
  QuickAction action, {
  required bool appLock,
}) async {
  final l10n = AppLocalizations.of(context);
  if (action.kind.appAction case final appAction?) {
    if (appLock && appAction == WorkloadAction.start) {
      final confirmed = await confirmAction(
        context,
        title: l10n.startTitle(action.target),
        body: l10n.shortcutConfirmBody,
        confirmLabel: l10n.actionStart,
        cancelLabel: l10n.cancel,
      );
      if (!confirmed || !context.mounted) return;
    }
    await runWorkloadAction(
      context,
      name: action.target,
      action: appAction,
      run: () => session.workloads.appAction(action.target, appAction),
    );
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  ProtectionTask? task;
  final found = await runWithFeedback(context, () async {
    final tasks = await session.protection.tasks(ProtectionKind.cloudSync);
    task = tasks.where((t) => '${t.id}' == action.target).firstOrNull;
  });
  if (!found || !context.mounted) return;
  final sync = task;
  if (sync == null) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.shortcutTaskMissing)));
    return;
  }
  if (appLock) {
    final confirmed = await confirmAction(
      context,
      title: l10n.runTitle(sync.name),
      body: l10n.shortcutConfirmBody,
      confirmLabel: l10n.taskRunNow,
      cancelLabel: l10n.cancel,
    );
    if (!confirmed || !context.mounted) return;
  }
  await runWithFeedback(
    context,
    () => session.protection.runNow(sync),
    success: l10n.taskStarted(sync.name),
  );
}
