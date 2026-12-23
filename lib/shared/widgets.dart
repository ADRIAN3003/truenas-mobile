import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import 'dialogs.dart';
import 'haptics.dart';
import 'theme.dart';
import 'viz_colors.dart';

/// The theme's readable foreground and soft background for a status
/// colour; the fixed chart status colours map onto the theme's tones.
(Color, Color) statusColors(BuildContext context, Color color) {
  final palette = AppPalette.of(context);
  return switch (color) {
    VizColors.good => palette.tone(StatusTone.good),
    VizColors.warning => palette.tone(StatusTone.warning),
    VizColors.critical => palette.tone(StatusTone.critical),
    _ => (color, color.withValues(alpha: 0.12)),
  };
}

/// A status shown as a tinted pill: an icon and a label in the status
/// colour. The fixed chart status colours map onto the theme's tones so the
/// text keeps its contrast in both themes.
class StatusLabel extends StatelessWidget {
  const StatusLabel({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = statusColors(context, color);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 10, 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 5),
          // Wraps at a large text size instead of running off its row.
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class LegendItem extends StatelessWidget {
  const LegendItem(this.color, this.label, {super.key});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

/// A horizontal bar split into segments by fraction, with 2 px gaps.
class SegmentedBar extends StatelessWidget {
  const SegmentedBar({super.key, required this.segments, this.height = 10});

  final List<(double, Color)> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final visible = segments.where((s) => s.$1 > 0.002).toList();
    return SizedBox(
      height: height,
      // Stretched, or the childless segments are laid out with no height.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              flex: math.max((visible[i].$1 * 1000).round(), 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: visible[i].$2,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Asks the user to confirm an action. With [typeToConfirm], the confirm
/// button only enables once that exact text is typed (for destructive
/// actions such as deleting a dataset). [details] sits under the body, for a
/// list of what the action affects.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  Widget? details,
  String? typeToConfirm,
  String? typeToConfirmHint,
  bool destructive = false,
}) async {
  var typed = '';
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final enabled = typeToConfirm == null || typed.trim() == typeToConfirm;
        return AppDialog(
          title: Text(title),
          message: body,
          scrollable: details != null,
          content: details == null && typeToConfirm == null
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?details,
                    if (typeToConfirm != null) ...[
                      if (details != null) const SizedBox(height: 16),
                      _TypeToConfirmField(
                        label: typeToConfirmHint,
                        onChanged: (text) => setState(() => typed = text),
                      ),
                    ],
                  ],
                ),
          actions: [
            dialogAction(
              context,
              label: cancelLabel,
              onPressed: () => Navigator.pop(context, false),
            ),
            dialogAction(
              context,
              label: confirmLabel,
              primary: true,
              destructive: destructive,
              onPressed: enabled ? () => Navigator.pop(context, true) : null,
            ),
          ],
        );
      },
    ),
  );
  if (confirmed == true) {
    if (destructive) {
      Haptics.warning();
    } else {
      Haptics.confirm();
    }
  }
  return confirmed ?? false;
}

/// The field of [confirmAction] that the user types the name into. It owns
/// its controller, so the controller outlives the dialog's closing animation.
class _TypeToConfirmField extends StatefulWidget {
  const _TypeToConfirmField({required this.label, required this.onChanged});

  final String? label;
  final ValueChanged<String> onChanged;

  @override
  State<_TypeToConfirmField> createState() => _TypeToConfirmFieldState();
}

class _TypeToConfirmFieldState extends State<_TypeToConfirmField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    autocorrect: false,
    decoration: InputDecoration(labelText: widget.label),
    onChanged: widget.onChanged,
  );
}

/// Shows a secret the server never returns again, with a button to copy it.
class SecretDialog extends StatelessWidget {
  const SecretDialog({
    super.key,
    required this.title,
    required this.body,
    required this.secret,
  });

  final String title;
  final String body;
  final String secret;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return AppDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(body),
          const SizedBox(height: 16),
          SelectableText(
            secret,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ],
      ),
      actions: [
        dialogAction(
          context,
          icon: Icons.copy,
          label: l10n.copy,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: secret));
            messenger.showSnackBar(SnackBar(content: Text(l10n.apiKeyCopied)));
          },
        ),
        dialogAction(
          context,
          label: l10n.done,
          primary: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
