import 'package:flutter/foundation.dart';

import '../../../application/backup/restore_backup.dart';

/// Coordinates a single staged restore from an encrypted backup archive.
class RestoreController extends ChangeNotifier {
  RestoreController({
    RestoreBackup? restoreBackup,
    RestoreBackup? restore,
    RestoreBackup? useCase,
    String Function()? suggestSourcePath,
    String Function()? sourcePathBuilder,
  })  : _restoreBackup = restoreBackup ?? restore ?? useCase,
        _suggestSourcePath = suggestSourcePath ?? sourcePathBuilder;

  final RestoreBackup? _restoreBackup;
  final String Function()? _suggestSourcePath;

  RestoreBackup get restoreBackup => _restoreBackup!;

  String sourcePath = '';
  String password = '';

  bool isRestoring = false;
  RestoreBackupResult? result;
  String? error;

  bool get canRestore =>
      sourcePath.isNotEmpty && password.isNotEmpty && !isRestoring;

  void setSourcePath(String value) {
    sourcePath = value;
    notifyListeners();
  }

  void setPassword(String value) {
    password = value;
    notifyListeners();
  }

  Future<void> restore() async {
    if (_suggestSourcePath != null && sourcePath.isEmpty) {
      final String suggested = _suggestSourcePath();
      if (suggested.isNotEmpty) {
        sourcePath = suggested;
      }
    }
    if (sourcePath.isEmpty) {
      error = 'restoreFileRequired';
      notifyListeners();
      return;
    }
    if (password.isEmpty) {
      error = 'restorePasswordRequired';
      notifyListeners();
      return;
    }
    isRestoring = true;
    error = null;
    result = null;
    notifyListeners();
    try {
      result = await restoreBackup.restore(
        sourcePath: sourcePath,
        password: password,
      );
    } catch (e) {
      error = _classify(e);
    } finally {
      isRestoring = false;
      notifyListeners();
    }
  }

  String _classify(Object error) {
    if (error is ArgumentError) {
      final String msg = error.message?.toString() ?? '';
      if (msg.contains('password')) return 'restorePasswordRequired';
      if (msg.contains('sourcePath') || msg.contains('source')) {
        return 'restoreFileRequired';
      }
      return 'restoreError';
    }
    final String type = error.runtimeType.toString();
    if (type.contains('FileSystemException') ||
        type.contains('FileNotFoundError')) {
      return 'restoreFileNotFound';
    }
    final String text = error.toString().toLowerCase();
    if (text.contains('not found') || text.contains('no such file')) {
      return 'restoreFileNotFound';
    }
    if (error is FormatException) {
      final String msg = error.message.toLowerCase();
      if (msg.contains('decrypt') || msg.contains('password')) {
        return 'restoreWrongPassword';
      }
      return 'restoreCorruptFile';
    }
    if (error is UnsupportedError) {
      return 'restoreCorruptFile';
    }
    if (error is StateError) {
      return 'restoreTreeExists';
    }
    return 'restoreError';
  }
}