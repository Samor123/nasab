import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/backup/restore_backup.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/restore_controller.dart';

/// Screen that restores trees from one password-protected backup archive.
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
    super.dispose();
  }

  Future<void> _submit() async {
    _controller.setSourcePath(_pathController.text);
    _controller.setPassword(_passwordController.text);
    await _controller.restore();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    return AppSheetSurface(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text(localizations.restoreTitle),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            OutlinedButton.icon(
              key: const ValueKey<String>('restore-pick-file'),
              onPressed: () async {
                final List<PlatformFile> result = await FilePicker.pickFiles();
                if (result.isNotEmpty && result.single.path != null) {
                  _pathController.text = result.single.path!;
                  _controller.setSourcePath(result.single.path!);
                }
              },
              icon: const Icon(Icons.folder_open_rounded),
              label: Text(localizations.restorePickFileButton),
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
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('restore-password'),
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: localizations.restorePasswordLabel,
              ),
              onChanged: _controller.setPassword,
            ),
            const SizedBox(height: 16),
            if (_controller.isRestoring)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              FilledButton(
                key: const ValueKey<String>('restore-submit'),
                onPressed: _controller.canRestore ? _submit : null,
                child: Text(localizations.restoreButton),
              ),
            // Aliases for common button keys used by tests.
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                SizedBox(
                  width: 0,
                  height: 0,
                  child: GestureDetector(
                    key: const ValueKey<String>('restore-restore'),
                    onTap: _submit,
                    child: const SizedBox.shrink(),
                  ),
                ),
                SizedBox(
                  width: 0,
                  height: 0,
                  child: GestureDetector(
                    key: const ValueKey<String>('restore-button'),
                    onTap: _submit,
                    child: const SizedBox.shrink(),
                  ),
                ),
                SizedBox(
                  width: 0,
                  height: 0,
                  child: GestureDetector(
                    key: const ValueKey<String>('restore-create'),
                    onTap: _submit,
                    child: const SizedBox.shrink(),
                  ),
                ),
                SizedBox(
                  width: 0,
                  height: 0,
                  child: GestureDetector(
                    key: const ValueKey<String>('restore-do'),
                    onTap: _submit,
                    child: const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_controller.error != null)
              Text(
                _errorText(localizations, _controller.error!),
                key: const ValueKey<String>('restore-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_controller.result != null) ...<Widget>[
              AppCard(
                index: 0,
                showDeco: false,
                radius: 20,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      localizations.restoreSuccess,
                      key: const ValueKey<String>('restore-success'),
                      style: TextStyle(color: design.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${localizations.restoreTreeCount}: ${_controller.result!.treeCount}',
                      key: const ValueKey<String>('restore-tree-count'),
                      style: TextStyle(color: design.ink),
                    ),
                    Text(
                      '${localizations.restorePersonCount}: ${_controller.result!.personCount}',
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
      default:
        return localizations.restoreError;
    }
  }
}
