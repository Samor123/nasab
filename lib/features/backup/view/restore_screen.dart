import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/backup/restore_backup.dart';
import '../../../domain/backup/backup_preview.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/restore_controller.dart';

/// Screen that previews and restores trees from one backup archive.
class RestoreScreen extends StatefulWidget {
  const RestoreScreen({
    super.key,
    this.controller,
    this.restoreBackup,
    this.restore,
    this.useCase,
    this.suggestSourcePath,
    this.sourcePathBuilder,
  });

  final RestoreController? controller;
  final RestoreBackup? restoreBackup;
  final RestoreBackup? restore;
  final RestoreBackup? useCase;
  final String Function()? suggestSourcePath;
  final String Function()? sourcePathBuilder;

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  late final RestoreController _controller;
  late final bool _ownsController;

  final TextEditingController _pathController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final Map<String, TextEditingController> _confirmControllers =
      <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = RestoreController(
        restoreBackup: widget.restoreBackup ?? widget.restore ?? widget.useCase,
        suggestSourcePath: widget.suggestSourcePath ?? widget.sourcePathBuilder,
      );
      _ownsController = true;
    }
    _controller.addListener(_onControllerChanged);
    if (_controller.sourcePath.isNotEmpty) {
      _pathController.text = _controller.sourcePath;
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _pathController.dispose();
    _passwordController.dispose();
    for (final TextEditingController controller in _confirmControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _confirmController(String treeId) {
    return _confirmControllers.putIfAbsent(
      treeId,
      () => TextEditingController(),
    );
  }

  Future<void> _inspect() async {
    _controller.setSourcePath(_pathController.text);
    if (_controller.requiresPassword) {
      _controller.setPassword(_passwordController.text);
    }
    for (final TextEditingController controller in _confirmControllers.values) {
      controller.clear();
    }
    await _controller.inspect();
  }

  Future<void> _submit() async {
    if (_controller.requiresPassword) {
      _controller.setPassword(_passwordController.text);
    }
    await _controller.restore();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final BackupPreview? preview = _controller.preview;
    final RestoreBackupResult? result = _controller.result;
    return AppSheetSurface(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text(
            localizations.restoreTitle,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('restore-pick-file'),
                  onPressed: () async {
                    final List<PlatformFile> result =
                        await FilePicker.pickFiles();
                    if (result.isNotEmpty && result.single.path != null) {
                      _pathController.text = result.single.path!;
                      _controller.setSourcePath(result.single.path!);
                    }
                  },
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(localizations.restorePickFileButton),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey<String>('restore-file-path'),
                controller: _pathController,
                decoration: InputDecoration(
                  labelText: localizations.restoreFileLabel,
                ),
                onChanged: _controller.setSourcePath,
              ),
              if (_controller.requiresPassword) ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<String>('restore-password'),
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: localizations.restorePasswordLabel,
                    helperText: localizations.restorePasswordLegacyHint,
                    helperMaxLines: 3,
                  ),
                  onChanged: _controller.setPassword,
                ),
              ],
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: FilledButton(
                  key: const ValueKey<String>('restore-inspect'),
                  onPressed: _controller.isInspecting || _controller.isRestoring
                      ? null
                      : _inspect,
                  child: _controller.isInspecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(localizations.restorePreviewButton),
                ),
              ),
              const SizedBox(height: 12),
              if (_controller.error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorText(localizations, _controller.error!),
                    key: const ValueKey<String>('restore-error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (preview != null) ...<Widget>[
                _buildPreview(context, localizations, design, preview),
                const SizedBox(height: 12),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: FilledButton(
                  key: const ValueKey<String>('restore-submit'),
                  onPressed:
                      (_controller.isRestoring || _controller.isInspecting) ||
                          preview == null
                      ? null
                      : _submit,
                  child: _controller.isRestoring
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(localizations.restoreButton),
                ),
              ),
              if (result != null) ...<Widget>[
                const SizedBox(height: 16),
                AppCard(
                  index: 0,
                  showDeco: false,
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          localizations.restoreSuccess,
                          key: const ValueKey<String>('restore-success'),
                          style: TextStyle(color: design.ink),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${localizations.restoreTreeCount}: ${_digits(context, '${result.treeCount}')}',
                        key: const ValueKey<String>('restore-tree-count'),
                        style: TextStyle(color: design.ink),
                      ),
                      Text(
                        '${localizations.restorePersonCount}: ${_digits(context, '${result.personCount}')}',
                        key: const ValueKey<String>('restore-person-count'),
                        style: TextStyle(color: design.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(
    BuildContext context,
    AppLocalizations localizations,
    AppDesignColors design,
    BackupPreview preview,
  ) {
    final bool replacing =
        _controller.conflictMode == RestoreConflictMode.replaceExisting;
    final Set<String> selected = _controller.selectedTreeIds;
    final List<BackupTreePreview> collidingSelected = preview.trees
        .where(
          (BackupTreePreview t) =>
              t.existsLocally &&
              (_controller.includeAllTrees || selected.contains(t.id)),
        )
        .toList();
    return Column(
      key: const ValueKey<String>('restore-preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppCard(
          index: 0,
          showDeco: false,
          radius: 20,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                localizations.restorePreviewTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                '${localizations.restoreVersionLabel}: ${_digits(context, '${preview.formatVersion}')}',
              ),
              Text(
                '${localizations.restoreChecksumLabel}: ${preview.checksum ?? '-'}',
                softWrap: true,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '${localizations.restoreMediaCount}: ${_digits(context, '${preview.mediaCount}')}',
              ),
              const SizedBox(height: 8),
              Text(
                localizations.restoreSelectTrees,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final BackupTreePreview tree in preview.trees)
                _selectionTile(
                  key: ValueKey<String>('restore-tree-${tree.id}'),
                  title: tree.name,
                  subtitle: <String>[
                    '${localizations.restorePersonCount}: ${_digits(context, '${tree.personCount}')}',
                    if (tree.existsLocally) localizations.restoreTreeCollision,
                  ].join(' · '),
                  selected:
                      _controller.includeAllTrees || selected.contains(tree.id),
                  onTap: () => _controller.selectTree(tree.id),
                ),
              _selectionTile(
                key: const ValueKey<String>('restore-all-trees'),
                title: localizations.restoreAllTrees,
                selected: _controller.includeAllTrees,
                onTap: _controller.selectAllTrees,
              ),
              const SizedBox(height: 8),
              Text(
                localizations.restoreConflictModeTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              _selectionTile(
                key: const ValueKey<String>('restore-mode-new-id'),
                title: localizations.restoreModeNewId,
                selected:
                    _controller.conflictMode ==
                    RestoreConflictMode.restoreAsNewId,
                onTap: () => _controller.setConflictMode(
                  RestoreConflictMode.restoreAsNewId,
                ),
              ),
              _selectionTile(
                key: const ValueKey<String>('restore-mode-replace'),
                title: localizations.restoreModeReplace,
                selected: replacing,
                onTap: () => _controller.setConflictMode(
                  RestoreConflictMode.replaceExisting,
                ),
              ),
              if (replacing) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  localizations.restorePreCopyNotice,
                  style: TextStyle(color: design.slate),
                ),
                for (final BackupTreePreview tree in collidingSelected) ...[
                  const SizedBox(height: 8),
                  TextField(
                    key: ValueKey<String>('restore-confirm-name-${tree.id}'),
                    controller: _confirmController(tree.id),
                    decoration: InputDecoration(
                      labelText: localizations.restoreConfirmNameLabel(
                        tree.name,
                      ),
                    ),
                    onChanged: (String value) =>
                        _controller.setReplaceConfirmation(tree.id, value),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _selectionTile({
    required Key key,
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Semantics(
      selected: selected,
      button: true,
      child: ListTile(
        key: key,
        contentPadding: EdgeInsets.zero,
        minVerticalPadding: 8,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        onTap: onTap,
      ),
    );
  }

  String _digits(BuildContext context, String value) {
    if (Localizations.localeOf(context).languageCode != 'ar') {
      return value;
    }
    const List<String> arabicDigits = <String>[
      '٠',
      '١',
      '٢',
      '٣',
      '٤',
      '٥',
      '٦',
      '٧',
      '٨',
      '٩',
    ];
    return value.replaceAllMapped(
      RegExp('[0-9]'),
      (Match match) => arabicDigits[int.parse(match.group(0)!)],
    );
  }

  String _errorText(AppLocalizations localizations, String key) {
    switch (key) {
      case 'restoreFileRequired':
        return localizations.restoreFileRequired;
      case 'restorePasswordRequired':
        return localizations.restorePasswordRequired;
      case 'restoreWrongPassword':
        return localizations.restoreWrongPassword;
      case 'restoreCorruptFile':
        return localizations.restoreCorruptFile;
      case 'restoreFileNotFound':
        return localizations.restoreFileNotFound;
      case 'restoreTreeExists':
        return localizations.restoreTreeExists;
      case 'restoreUnsupportedVersion':
        return localizations.restoreUnsupportedVersion;
      case 'restoreChecksumMismatch':
        return localizations.restoreChecksumMismatch;
      case 'restoreLimitExceeded':
        return localizations.restoreLimitExceeded;
      case 'restoreForbiddenUnion':
        return localizations.restoreForbiddenUnion;
      case 'restoreInvalidStructure':
        return localizations.restoreInvalidStructure;
      case 'restoreSelectionRequired':
        return localizations.restoreSelectionRequired;
      case 'restoreTreeMissing':
        return localizations.restoreTreeMissing;
      case 'restoreNameConfirmationRequired':
        return localizations.restoreNameConfirmationRequired;
      case 'restorePreCopyFailed':
        return localizations.restorePreCopyFailed;
      default:
        return localizations.restoreError;
    }
  }
}
