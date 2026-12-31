import 'package:flutter/foundation.dart';

import '../../../application/backup/restore_backup.dart';
import '../../../domain/backup/backup_errors.dart';
import '../../../domain/backup/backup_preview.dart';
import '../../../domain/family/family_tree.dart';

/// Coordinates a single staged restore from a backup archive.
class RestoreController extends ChangeNotifier {
  RestoreController({
    RestoreBackup? restoreBackup,
    RestoreBackup? restore,
    RestoreBackup? useCase,
    String Function()? suggestSourcePath,
    String Function()? sourcePathBuilder,
  }) : _restoreBackup = (restoreBackup ?? restore ?? useCase)!,
       _suggestSourcePath = suggestSourcePath ?? sourcePathBuilder;

  final RestoreBackup _restoreBackup;
  final String Function()? _suggestSourcePath;

  RestoreBackup get restoreBackup => _restoreBackup;

  String sourcePath = '';
  String password = '';

  bool isInspecting = false;
  bool isRestoring = false;
  bool requiresPassword = false;
  BackupPreview? preview;
  RestoreBackupResult? result;
  String? error;

  RestoreConflictMode conflictMode = RestoreConflictMode.restoreAsNewId;
  final Set<String> _selectedTreeIds = <String>{};
  bool _includeAllTrees = false;
  final Map<String, String> _replaceConfirmations = <String, String>{};

  Set<String> get selectedTreeIds => Set<String>.unmodifiable(_selectedTreeIds);
  bool get includeAllTrees => _includeAllTrees;

  bool get canRestore =>
      !isRestoring &&
      !isInspecting &&
      preview != null &&
      sourcePath.isNotEmpty &&
      (_includeAllTrees || _selectedTreeIds.isNotEmpty);

  void setSourcePath(String value) {
    if (value == sourcePath) return;
    sourcePath = value;
    password = '';
    requiresPassword = false;
    preview = null;
    result = null;
    error = null;
    conflictMode = RestoreConflictMode.restoreAsNewId;
    _selectedTreeIds.clear();
    _includeAllTrees = false;
    _replaceConfirmations.clear();
    notifyListeners();
  }

  void setPassword(String value) {
    password = value;
  }

  void selectTree(String treeId) {
    _selectedTreeIds
      ..clear()
      ..add(treeId);
    _includeAllTrees = false;
    notifyListeners();
  }

  void selectAllTrees() {
    _includeAllTrees = true;
    _selectedTreeIds
      ..clear()
      ..addAll(
        (preview?.trees ?? const <BackupTreePreview>[]).map(
          (BackupTreePreview t) => t.id,
        ),
      );
    notifyListeners();
  }

  void setConflictMode(RestoreConflictMode mode) {
    conflictMode = mode;
    notifyListeners();
  }

  void setReplaceConfirmation(String treeId, String value) {
    _replaceConfirmations[treeId] = value;
  }

  Future<void> inspect() async {
    if (isInspecting || isRestoring) return;
    if (sourcePath.isEmpty && _suggestSourcePath != null) {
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
    isInspecting = true;
    error = null;
    result = null;
    notifyListeners();
    try {
      final BackupPreview next = await _restoreBackup.preview(
        sourcePath: sourcePath,
        password: password.isEmpty ? null : password,
      );
      preview = next;
      if (!next.isLegacy || password.isEmpty) {
        requiresPassword = false;
      }
      _selectedTreeIds
        ..clear()
        ..addAll(
          next.trees.isEmpty ? const <String>[] : <String>[next.trees.first.id],
        );
      _includeAllTrees = false;
      conflictMode = RestoreConflictMode.restoreAsNewId;
      _replaceConfirmations.clear();
    } on BackupPasswordRequiredException {
      requiresPassword = true;
      preview = null;
      error = null;
    } on BackupException catch (e) {
      preview = null;
      error = _mapError(e);
      if (e is BackupWrongPasswordException) {
        requiresPassword = true;
      }
    } catch (_) {
      preview = null;
      error = 'restoreError';
    } finally {
      isInspecting = false;
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (isRestoring) return;
    if (sourcePath.isEmpty) {
      error = 'restoreFileRequired';
      notifyListeners();
      return;
    }
    if (preview == null) {
      error = 'restoreFileRequired';
      notifyListeners();
      return;
    }
    if (!_includeAllTrees && _selectedTreeIds.isEmpty) {
      error = 'restoreSelectionRequired';
      notifyListeners();
      return;
    }
    isRestoring = true;
    error = null;
    result = null;
    notifyListeners();
    try {
      result = await _restoreBackup.restore(
        sourcePath: sourcePath,
        password: password.isEmpty ? null : password,
        selectedTreeIds: _includeAllTrees
            ? const <FamilyTreeId>[]
            : _selectedTreeIds.map(FamilyTreeId.new).toList(),
        includeAllTrees: _includeAllTrees,
        conflictMode: conflictMode,
        replaceConfirmations: Map<String, String>.unmodifiable(
          _replaceConfirmations,
        ),
      );
    } on BackupException catch (e) {
      error = _mapError(e);
    } catch (_) {
      error = 'restoreError';
    } finally {
      isRestoring = false;
      notifyListeners();
    }
  }

  String _mapError(BackupException error) {
    switch (error) {
      case BackupFileNotFoundException():
        return 'restoreFileNotFound';
      case BackupPasswordRequiredException():
        return 'restorePasswordRequired';
      case BackupWrongPasswordException():
        return 'restoreWrongPassword';
      case BackupCorruptException():
        return 'restoreCorruptFile';
      case BackupUnsupportedVersionException():
        return 'restoreUnsupportedVersion';
      case BackupChecksumMismatchException():
        return 'restoreChecksumMismatch';
      case BackupLimitExceededException():
        return 'restoreLimitExceeded';
      case BackupValidationException(kind: BackupValidationKind.forbiddenUnion):
        return 'restoreForbiddenUnion';
      case BackupValidationException():
        return 'restoreInvalidStructure';
      case BackupSelectionRequiredException():
        return 'restoreSelectionRequired';
      case BackupSelectedTreeMissingException():
        return 'restoreTreeMissing';
      case BackupReplaceConfirmationException():
        return 'restoreNameConfirmationRequired';
      case BackupPreRestoreCopyException():
        return 'restorePreCopyFailed';
      case BackupRestoreFailedException():
        return 'restoreError';
    }
  }
}
