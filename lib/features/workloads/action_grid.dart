import 'package:flutter/material.dart';

/// The actions of an app or a virtual machine: the main one across, the short
/// ones shared out over rows, long labels on rows of their own.
/// The app's actions as buttons of one width: the main one on its own line,
/// the others side by side.
class ActionGrid extends StatelessWidget {
  const ActionGrid({
    super.key,
    this.primary,
    required this.buttons,
    this.wide = const [],
  });

  final Widget? primary;

  /// Short labels, shared out over rows.
  final List<Widget> buttons;

  /// Long labels, each on a row of its own so no word is broken.
  final List<Widget> wide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // One button a line at large text, so words are not broken.
      final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? 1
          : constraints.maxWidth >= 480
          ? 3
          : 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          ?primary,
          for (var i = 0; i < buttons.length; i += columns)
            Row(
              spacing: 8,
              children: [
                for (final button in buttons.skip(i).take(columns))
                  Expanded(child: button),
              ],
            ),
          ...wide,
        ],
      );
    },
  );
}
