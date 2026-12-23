import 'package:flutter/material.dart';

import '../../core/api/containers_api.dart';
import '../../core/models/containers.dart';
import '../../core/session/truenas_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/connect_dialogs.dart';
import '../../shared/haptics.dart';
import '../../shared/ui.dart';
import '../sharing/sharing_widgets.dart';
import '../storage/storage_helpers.dart';
import 'container_image_screen.dart';
import 'vm_form_fields.dart';

typedef _Options = ({List<String> pools, NicChoices nics});

/// Creates a container, or edits [container]'s settings. A new one can get a
/// network adapter in the same step; other devices are added from the
/// container's own screen. Pops `true` once the server has taken it.
class ContainerEditScreen extends StatefulWidget {
  const ContainerEditScreen({super.key, required this.session, this.container});

  final TrueNasSession session;
  final ContainerDetails? container;

  @override
  State<ContainerEditScreen> createState() => _ContainerEditScreenState();
}

class _ContainerEditScreenState extends State<ContainerEditScreen>
    with LoadState<ContainerEditScreen, _Options> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.container;
  late final _name = TextEditingController(text: _old?.name);
  late final _description = TextEditingController(text: _old?.description);
  late final _memory = TextEditingController(
    text: _old?.memory?.toString() ?? '',
  );
  late final _cpuset = TextEditingController(text: _old?.cpuset ?? '');
  late final _shutdown = TextEditingController(
    text: '${_old?.shutdownTimeout ?? 90}',
  );
  late bool _autostart = _old?.autostart ?? true;
  late String _time = _old?.time ?? 'LOCAL';

  // Only for a new container.
  ContainerImage? _image;
  String? _version;
  String? _pool;
  bool _addNic = true;
  String? _attach;

  bool _saving = false;
  double? _percent;
  String _progress = '';

  ContainersApi get _api => widget.session.containers;

  bool get _creating => _old == null;

  @override
  Future<_Options> fetch() async {
    if (!_creating) {
      return (
        pools: const <String>[],
        nics: (bridges: const <String>[], macvlans: const <String>[]),
      );
    }
    final (pools, preferred, nics) = await (
      _api.pools(),
      _api.preferredPool(),
      _api.nicChoices(),
    ).wait;
    _pool ??= pools.contains(preferred) ? preferred : pools.firstOrNull;
    return (pools: pools, nics: nics);
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _memory, _cpuset, _shutdown]) {
      c.dispose();
    }
    super.dispose();
  }

  ContainerSettings get _settings => ContainerSettings(
    name: _name.text.trim(),
    description: _description.text.trim(),
    autostart: _autostart,
    memory: int.tryParse(_memory.text.trim()),
    cpuset: _cpuset.text.trim().isEmpty ? null : _cpuset.text.trim(),
    time: _time,
    shutdownTimeout: int.tryParse(_shutdown.text.trim()) ?? 90,
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      Haptics.warning();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final settings = _settings;
    if (!_creating) {
      setState(() => _saving = true);
      final ok = await runWithFeedback(
        context,
        () => _api.update(_old!.id, settings.changesFrom(_old)),
        success: l10n.vmSaved(settings.name),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (ok) Navigator.pop(context, true);
      return;
    }
    // Downloading the image can outlast this screen, so what it says at the
    // end must not need it.
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _percent = null;
      _progress = '';
    });
    String message;
    var created = false;
    try {
      final nicError = await _api.create(
        settings: settings,
        pool: _pool!,
        image: _image!.name,
        version: _version!,
        addNic: _addNic,
        nicAttach: _attach,
        onProgress: (percent, text) {
          if (!mounted) return;
          setState(() {
            _percent = percent;
            _progress = text;
          });
        },
      );
      created = true;
      message = nicError == null
          ? l10n.vmCreated(settings.name)
          : l10n.ctCreatedNoNic(
              settings.name,
              describeConnectError(l10n, nicError),
            );
      nicError == null ? Haptics.confirm() : Haptics.warning();
    } catch (error) {
      message = describeConnectError(l10n, error);
      Haptics.warning();
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (!mounted) return;
    setState(() => _saving = false);
    if (created) Navigator.pop(context, true);
  }

  Future<void> _pickImage(FormFieldState<ContainerImage> field) async {
    final image = await Navigator.push<ContainerImage>(
      context,
      MaterialPageRoute<ContainerImage>(
        builder: (_) => ContainerImageScreen(session: widget.session),
      ),
    );
    if (image == null || !mounted) return;
    field
      ..didChange(image)
      // Clears "Required" once there is one.
      ..validate();
    setState(() {
      _image = image;
      _version = image.versions.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final noPool = _creating && (data?.pools.isEmpty ?? false);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _creating ? l10n.ctCreateTitle : l10n.vmEditTitle(_old!.name),
        ),
        actions: [
          TextButton(
            onPressed: data == null || _saving || noPool ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: AsyncBody<_Options>(
        value: data,
        error: error,
        onRefresh: load,
        // The form stays in the tree while creating, so a refusal comes back
        // to what was typed.
        builder: (options) => Stack(
          children: [
            Offstage(
              offstage: _saving && _creating,
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: _fields(context, options),
                    ),
                  ),
                ),
              ),
            ),
            if (_saving && _creating) _creatingView(context),
          ],
        ),
      ),
    );
  }

  Widget _creatingView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final percent = _percent;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.ctCreating(_name.text.trim()),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: percent == null ? null : percent / 100,
            ),
            const SizedBox(height: 8),
            Text(_progress, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Text(
              _addNic ? l10n.ctCreatingNote : l10n.ctCreatingNoteNoNic,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fields(BuildContext context, _Options options) {
    final l10n = AppLocalizations.of(context);
    Widget gap(Widget child) =>
        Padding(padding: const EdgeInsets.only(top: 12), child: child);
    final stopped = _old?.isStopped ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_saving && !_creating) const LinearProgressIndicator(),
        if (!_creating)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l10n.ctEditNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (_creating && options.pools.isEmpty) EmptyCard(l10n.ctNoPool),
        SectionHeader(l10n.vmSectionGeneral),
        if (_creating) ...[
          gap(_imageField(context)),
          if (_image case final image? when image.versions.length > 1)
            gap(
              vmChoiceField(
                // A new image starts from its own newest version.
                key: ValueKey(image.name),
                label: l10n.ctImageVersion,
                value: _version,
                options: {for (final v in image.versions) v: v},
                onChanged: (v) => _version = v,
              ),
            ),
        ],
        gap(
          TextFormField(
            controller: _name,
            enabled: stopped,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.vmName,
              helperText: stopped ? l10n.ctNameHelp : l10n.ctNameStopFirst,
              helperMaxLines: 3,
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? l10n.validationRequired : null,
          ),
        ),
        gap(
          vmTextField(
            context,
            controller: _description,
            label: l10n.vmDescription,
            required: false,
          ),
        ),
        if (_creating && options.pools.isNotEmpty)
          gap(
            vmChoiceField(
              label: l10n.vmDevicePool,
              value: _pool,
              options: {for (final p in options.pools) p: p},
              onChanged: (v) => setState(() => _pool = v),
            ),
          ),
        if (_creating) ..._network(context, options.nics),
        SectionHeader(l10n.ctSectionResources),
        gap(
          vmNumberField(
            context,
            controller: _memory,
            label: l10n.ctMemory,
            helper: l10n.ctMemoryHelp,
            min: 20,
            optional: true,
          ),
        ),
        gap(
          TextFormField(
            controller: _cpuset,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.ctCpuset,
              helperText: l10n.ctCpusetHelp,
              helperMaxLines: 3,
            ),
            validator: (v) {
              final text = (v ?? '').trim();
              return text.isEmpty ||
                      RegExp(r'^\d+(-\d+)?(,\d+(-\d+)?)*$').hasMatch(text)
                  ? null
                  : l10n.ctCpusetInvalid;
            },
          ),
        ),
        SectionHeader(l10n.ctSectionStartup),
        AppSwitchTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.vmAutostartField),
          value: _autostart,
          onChanged: (v) => setState(() => _autostart = v),
        ),
        gap(
          vmChoiceField(
            label: l10n.ctClock,
            value: _time,
            options: {'LOCAL': l10n.vmClockLocal, 'UTC': 'UTC'},
            onChanged: (v) => setState(() => _time = v ?? 'LOCAL'),
          ),
        ),
        gap(
          vmNumberField(
            context,
            controller: _shutdown,
            label: l10n.vmShutdownTimeout,
            helper: l10n.ctShutdownHelp,
            min: 5,
            max: 300,
          ),
        ),
      ],
    );
  }

  Widget _imageField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FormField<ContainerImage>(
      validator: (image) => image == null ? l10n.validationRequired : null,
      builder: (field) {
        final image = field.value;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _pickImage(field),
          child: InputDecorator(
            isEmpty: image == null,
            decoration: InputDecoration(
              labelText: l10n.ctImage,
              errorText: field.errorText,
              suffixIcon: const Chevron(),
            ),
            child: image == null
                ? null
                : Text(
                    [image.title, ?image.variant].join(' · '),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          ),
        );
      },
    );
  }

  List<Widget> _network(BuildContext context, NicChoices nics) {
    final l10n = AppLocalizations.of(context);
    final options = {
      for (final name in [...nics.bridges, ...nics.macvlans]) name: name,
    };
    return [
      SectionHeader(l10n.ctSectionNetwork),
      AppSwitchTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.vmNewNic),
        subtitle: Text(l10n.ctNicHelp),
        value: _addNic,
        onChanged: (v) => setState(() => _addNic = v),
      ),
      if (_addNic && options.isNotEmpty) ...[
        const SizedBox(height: 8),
        vmChoiceField(
          label: l10n.vmNicAttach,
          value: _attach,
          options: options,
          noneLabel: l10n.ctNicDefaultBridge,
          onChanged: (v) => setState(() => _attach = v),
        ),
      ],
    ];
  }
}
