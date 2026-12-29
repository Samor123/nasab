import 'package:flutter/foundation.dart';

import '../../../application/backup/create_backup.dart';

/// Coordinates a single encrypted backup creation from the UI.
class BackupController extends ChangeNotifier {
  BackupController({
    required this.createBackup,
    required this.suggestDestinationPath,
  });

  final CreateBackup createBackup;
  final String Function() suggestDestinationPath;

  String password = '';
  String confirmPassword = '';

  bool isCreating = false;
  CreateBackupResult? result;
  String? error;

  bool get canCreate =>
      password.isNotEmpty && confirmPassword.isNotEmpty && !isCreating;

  void setPassword(String value) {
    password = value;
    notifyListeners();
  }

  void setConfirmPassword(String value) {
    confirmPassword = value;
    notifyListeners();
  }

  Future<void> create() async {
    if (password.isEmpty) {
      error = 'passwordRequired';
      notifyListeners();
      return;
    }
    if (password != confirmPassword) {
      error = 'passwordMismatch';
      notifyListeners();
      return;
    }
    isCreating = true;
    error = null;
    result = null;
    notifyListeners();
    try {
      result = await createBackup.create(
        password: password,
        destinationPath: suggestDestinationPath(),
      );
    } catch (_) {
      error = 'backupError';
    } finally {
      isCreating = false;
      notifyListeners();
    }
  }
}
