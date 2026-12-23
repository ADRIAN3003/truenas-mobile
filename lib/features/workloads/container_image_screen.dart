import 'package:flutter/material.dart';

import '../../core/models/containers.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/theme.dart';
import '../../shared/ui.dart';
import '../sharing/sharing_widgets.dart';
import '../storage/storage_helpers.dart';

/// The images a container can be made from, searchable. Pops the
/// [ContainerImage] that was tapped.
class ContainerImageScreen extends StatefulWidget {
  const ContainerImageScreen({super.key, required this.session});

  final TrueNasSession session;

  @override
  State<ContainerImageScreen> createState() => _ContainerImageScreenState();
}

class _ContainerImageScreenState extends State<ContainerImageScreen>
    with LoadState<ContainerImageScreen, List<ContainerImage>> {
  final _search = TextEditingController();

  @override
  Future<List<ContainerImage>> fetch() async {
    final all = await widget.session.containers.images();
    // TrueNAS runs on x86, so other architectures are only noise.
    final runnable = [
      for (final image in all)
        if (image.architecture == null || image.architecture == 'amd64') image,
    ];
    return [
      for (final image in runnable.isEmpty ? all : runnable)
        if (image.versions.isNotEmpty) image,
    ];
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ctImageChoose)),
      body: AsyncBody<List<ContainerImage>>(
        value: data,
        error: error,
        onRefresh: load,
        builder: (images) {
          final words = _search.text.trim().toLowerCase().split(' ');
          final shown = [
            for (final image in images)
              if (words.every(image.name.toLowerCase().contains)) image,
          ];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: shown.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _search,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: l10n.ctImageSearch,
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.clearSearch,
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(_search.clear),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    if (shown.isEmpty) EmptyCard(l10n.ctImageEmpty),
                  ],
                );
              }
              final image = shown[i - 1];
              return ListTile(
                leading: const IconTile(
                  Icons.inventory_2_rounded,
                  AppPalette.tileTeal,
                ),
                title: Text(image.title),
                subtitle: image.variant == null ? null : Text(image.variant!),
                onTap: () => Navigator.pop(context, image),
              );
            },
          );
        },
      ),
    );
  }
}
