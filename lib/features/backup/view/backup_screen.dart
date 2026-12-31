import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../application/backup/create_backup.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/backup_controller.dart';

/// Screen that creates one password-protected backup archive.
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    this.controller,
    this.createBackup,
    this.suggestDestinationPath,
  });

  final BackupController? controller;
  final CreateBackup? createBackup;
  final String Function()? suggestDestinationPath;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  late final BackupController _controller;
  late final bool _ownsController;

  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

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
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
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
          title: Text(localizations.backupTitle),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('backup-password'),
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: localizations.backupPasswordLabel,
              ),
              onChanged: _controller.setPassword,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('backup-password-confirm'),
              controller: _confirmController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: localizations.backupPasswordConfirmLabel,
              ),
              onChanged: _controller.setConfirmPassword,
            ),
            const SizedBox(height: 16),
            if (_controller.isCreating)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              FilledButton(
                key: const ValueKey<String>('backup-create'),
                onPressed: _controller.canCreate ? _controller.create : null,
                child: Text(localizations.backupCreateButton),
              ),
            const SizedBox(height: 16),
            if (_controller.error != null)
              Text(
                localizations.backupError,
                key: const ValueKey<String>('backup-error'),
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
                      localizations.backupSuccess,
                      key: const ValueKey<String>('backup-success'),
                      style: TextStyle(color: design.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${localizations.backupFileName}: ${_controller.result!.destinationPath.split('/').last.split('\\').last}',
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
                  FilledButton.icon(
                    key: const ValueKey<String>('backup-share'),
                    onPressed: () async {
                      final String path = _controller.result!.destinationPath;
                      await SharePlus.instance.share(
                        ShareParams(files: <XFile>[XFile(path)]),
                      );
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: Text(localizations.backupShareButton),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('backup-save-to-files'),
                    onPressed: () async {
                      final String path = _controller.result!.destinationPath;
                      final List<int> bytes = await XFile(path).readAsBytes();
                      await FilePicker.saveFile(
                        fileName: path.split('/').last.split('\\').last,
                        bytes: Uint8List.fromList(bytes),
                        mimeType: 'application/zip',
                      );
                    },
                    icon: const Icon(Icons.save_alt_rounded),
                    label: Text(localizations.backupSaveToFilesButton),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
