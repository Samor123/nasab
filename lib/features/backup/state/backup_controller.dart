import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../application/backup/create_backup.dart';
import '../../../domain/backup/backup_errors.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/ports/backup_temp_storage.dart';

/// Coordinates a single passwordless backup creation from the UI.
class BackupController extends ChangeNotifier {
  BackupController({
    required this.createBackup,
    required this.suggestDestinationPath,
    this.tempStorage,
    List<FamilyTree> availableTrees = const <FamilyTree>[],
    String? initialTreeId,
  }) : availableTrees = List<FamilyTree>.unmodifiable(availableTrees) {
    if (this.availableTrees.isNotEmpty) {
      final String? preferred = initialTreeId;
      if (preferred != null &&
          this.availableTrees.any((FamilyTree t) => t.id.value == preferred)) {
        _selectedTreeIds.add(preferred);
      } else {
        _selectedTreeIds.add(this.availableTrees.first.id.value);
      }
    }
  }

  final CreateBackup createBackup;
  final String Function() suggestDestinationPath;
  final BackupTempStorage? tempStorage;
  final List<FamilyTree> availableTrees;

  final Set<String> _selectedTreeIds = <String>{};
  bool _includeAllTrees = false;

  Set<String> get selectedTreeIds => Set<String>.unmodifiable(_selectedTreeIds);
  bool get includeAllTrees => _includeAllTrees;

  bool isCreating = false;
  CreateBackupResult? result;
  String? error;

  bool get canCreate =>
      !isCreating &&
      ((includeAllTrees && availableTrees.isNotEmpty) ||
          (!includeAllTrees && _selectedTreeIds.isNotEmpty));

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
      ..addAll(availableTrees.map((FamilyTree t) => t.id.value));
    notifyListeners();
  }

  Future<void> create() async {
    if (isCreating) return;
    if (!canCreate) {
      error = 'backupError';
      notifyListeners();
      return;
    }
    isCreating = true;
    error = null;
    result = null;
    notifyListeners();
    String? destinationPath;
    try {
      final String suggested = suggestDestinationPath();
      final String baseName = _basename(
        suggested.isEmpty ? 'nasab-backup.zip' : suggested,
      );
      final String destination = tempStorage != null
          ? await tempStorage!.preparePath(baseName)
          : suggested;
      destinationPath = destination;
      result = await createBackup.create(
        destinationPath: destination,
        selectedTreeIds: _includeAllTrees
            ? const <FamilyTreeId>[]
            : _selectedTreeIds.map(FamilyTreeId.new).toList(),
        includeAllTrees: _includeAllTrees,
      );
      destinationPath = result!.destinationPath;
    } on BackupException catch (e) {
      error = _mapError(e);
      await _deleteTemp(destinationPath);
    } catch (_) {
      error = 'backupError';
      await _deleteTemp(destinationPath);
    } finally {
      isCreating = false;
      notifyListeners();
    }
  }

  Future<void> discardResult() async {
    final CreateBackupResult? current = result;
    result = null;
    if (current != null) {
      await tempStorage?.delete(current.destinationPath);
    }
    notifyListeners();
  }

  Future<void> _deleteTemp(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      await tempStorage?.delete(path);
    } catch (_) {
      // Best-effort cleanup of internal temporary archives.
    }
  }

  String _mapError(BackupException error) {
    // Backup creation only exposes a generic localized failure string.
    return 'backupError';
  }

  static String _basename(String path) {
    final String normalized = path.replaceAll('\\', '/');
    final List<String> parts = normalized.split('/');
    return parts.isEmpty ? path : parts.last;
  }

  @override
  void dispose() {
    final CreateBackupResult? current = result;
    result = null;
    if (current != null) {
      final BackupTempStorage? storage = tempStorage;
      if (storage != null) {
        unawaited(storage.delete(current.destinationPath).catchError((_) {}));
      }
    }
    super.dispose();
  }
}
