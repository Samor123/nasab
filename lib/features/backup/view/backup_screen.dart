import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../application/backup/create_backup.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/ports/backup_temp_storage.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/backup_controller.dart';

/// Screen that creates one passwordless backup archive for the selected trees.
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    this.controller,
    this.createBackup,
    this.suggestDestinationPath,
    this.tempStorage,
    this.availableTrees = const <FamilyTree>[],
    this.initialTreeId,
    this.onShare,
    this.onSaveToFiles,
  });

  final BackupController? controller;
  final CreateBackup? createBackup;
  final String Function()? suggestDestinationPath;
  final BackupTempStorage? tempStorage;
  final List<FamilyTree> availableTrees;
  final String? initialTreeId;
  final Future<void> Function(String path)? onShare;
  final Future<bool> Function(String path, Uint8List bytes)? onSaveToFiles;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  late final BackupController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = BackupController(
        createBackup: widget.createBackup!,
        suggestDestinationPath: widget.suggestDestinationPath!,
        tempStorage: widget.tempStorage,
        availableTrees: widget.availableTrees,
        initialTreeId: widget.initialTreeId,
      );
      _ownsController = true;
    }
    _controller.addListener(_onControllerChanged);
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
    super.dispose();
  }

  Future<void> _share() async {
    final CreateBackupResult? result = _controller.result;
    if (result == null) return;
    final String path = result.destinationPath;
    try {
      final Future<void> Function(String path)? onShare = widget.onShare;
      if (onShare != null) {
        await onShare(path);
      } else {
        await SharePlus.instance.share(
          ShareParams(files: <XFile>[XFile(path)]),
        );
      }
    } finally {
      await _controller.discardResult();
    }
  }

  Future<void> _saveToFiles() async {
    final CreateBackupResult? result = _controller.result;
    if (result == null) return;
    final String path = result.destinationPath;
    try {
      final Uint8List bytes = await XFile(path).readAsBytes();
      final Future<bool> Function(String path, Uint8List bytes)? onSave =
          widget.onSaveToFiles;
      if (onSave != null) {
        await onSave(path, bytes);
      } else {
        await FilePicker.saveFile(
          fileName: _basename(path),
          bytes: bytes,
          mimeType: 'application/zip',
        );
      }
    } finally {
      await _controller.discardResult();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final CreateBackupResult? result = _controller.result;
    return AppSheetSurface(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text(
            localizations.backupTitle,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                localizations.restoreSelectTrees,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              for (final FamilyTree tree in _controller.availableTrees)
                _selectionTile(
                  key: ValueKey<String>('backup-tree-${tree.id.value}'),
                  title: tree.name,
                  selected:
                      !_controller.includeAllTrees &&
                      _controller.selectedTreeIds.contains(tree.id.value),
                  onTap: () => _controller.selectTree(tree.id.value),
                ),
              if (_controller.availableTrees.isNotEmpty)
                _selectionTile(
                  key: const ValueKey<String>('backup-all-trees'),
                  title: localizations.backupAllTrees,
                  selected: _controller.includeAllTrees,
                  onTap: _controller.selectAllTrees,
                ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: FilledButton(
                  key: const ValueKey<String>('backup-create'),
                  onPressed: _controller.canCreate ? _controller.create : null,
                  child: _controller.isCreating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(localizations.backupCreateButton),
                ),
              ),
              const SizedBox(height: 16),
              if (_controller.error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    localizations.backupError,
                    key: const ValueKey<String>('backup-error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (result != null) ...<Widget>[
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
                          localizations.backupSuccess,
                          key: const ValueKey<String>('backup-success'),
                          style: TextStyle(color: design.ink),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${localizations.backupFileName}: ${_basename(result.destinationPath)}',
                        key: const ValueKey<String>('backup-file-name'),
                        style: TextStyle(color: design.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      child: FilledButton.icon(
                        key: const ValueKey<String>('backup-share'),
                        onPressed: _share,
                        icon: const Icon(Icons.share_rounded),
                        label: Text(localizations.backupShareButton),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      child: OutlinedButton.icon(
                        key: const ValueKey<String>('backup-save-to-files'),
                        onPressed: _saveToFiles,
                        icon: const Icon(Icons.save_alt_rounded),
                        label: Text(localizations.backupSaveToFilesButton),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      child: TextButton(
                        key: const ValueKey<String>('backup-cancel'),
                        onPressed: _controller.discardResult,
                        child: Text(localizations.backupCancelButton),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectionTile({
    required Key key,
    required String title,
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
        onTap: onTap,
      ),
    );
  }

  static String _basename(String path) {
    final String normalized = path.replaceAll('\\', '/');
    final List<String> parts = normalized.split('/');
    return parts.isEmpty ? path : parts.last;
  }
}
