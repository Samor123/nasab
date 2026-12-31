import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../application/family/local_tree_catalog.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/ports/family_repository.dart';

/// Raised when the repository lists a tree id that cannot be loaded.
class TreesLoadException implements Exception {
  const TreesLoadException(this.treeId);

  final FamilyTreeId treeId;

  @override
  String toString() => 'TreesLoadException(${treeId.value})';
}

/// Notifies the app shell when the local tree catalog changes.
///
/// The controller owns the current immutable [LocalTreeCatalog] for the
/// session. Repository writes and deletes run through one FIFO queue so no two
/// writes overlap, a delete waits for earlier saves, and a late save can never
/// resurrect a deleted tree. Unsaved optimistic edits are rolled back on
/// failure and reported through [writeError] / [flush].
class LocalTreesController extends ChangeNotifier {
  final FamilyRepository? _repository;

  /// Repository backing this controller, if any.
  FamilyRepository? get repository => _repository;

  final List<Future<void>> _pendingSaves = <Future<void>>[];

  LocalTreesController({LocalTreeCatalog? initial, this._repository})
    : _catalog = initial ?? LocalTreeCatalog.empty() {
    _lastPersisted.addAll(<FamilyTreeId, FamilyTree>{
      for (final FamilyTree tree in _catalog.trees) tree.id: tree,
    });
    _nextId = _nextIdAbove(_catalog.trees);
  }

  static Future<LocalTreesController> load({
    required FamilyRepository repository,
  }) async {
    final List<FamilyTreeId> ids = await repository.listTreeIds();
    final List<FamilyTree> trees = <FamilyTree>[];
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await repository.loadTree(id);
      if (tree == null) {
        throw TreesLoadException(id);
      }
      trees.add(tree);
    }
    final LocalTreeCatalog catalog = trees.isEmpty
        ? LocalTreeCatalog.empty()
        : LocalTreeCatalog.fromTrees(trees);
    return LocalTreesController(initial: catalog, repository: repository);
  }

  LocalTreeCatalog _catalog;
  final Map<FamilyTreeId, FamilyTree> _lastPersisted =
      <FamilyTreeId, FamilyTree>{};
  final Map<FamilyTreeId, int> _latestOpSeq = <FamilyTreeId, int>{};
  final Set<FamilyTreeId> _deletingIds = <FamilyTreeId>{};
  Future<void> _queueTail = Future<void>.value();
  int _sequence = 0;
  int _nextId = 1;
  Object? _writeError;

  LocalTreeCatalog get catalog => _catalog;

  /// Local trees in creation order.
  List<FamilyTree> get trees => _catalog.trees;

  FamilyTreeId? get activeTreeId => _catalog.activeTreeId;

  FamilyTree? get activeTree => _catalog.activeTree;

  bool get hasTrees => _catalog.isNotEmpty;

  bool get isEmpty => _catalog.isEmpty;

  FamilyTree? treeById(FamilyTreeId id) => _catalog.treeById(id);

  /// Last save failure that has not been dismissed, or `null`.
  Object? get writeError => _writeError;

  /// Futures for repository writes scheduled by this controller.
  List<Future<void>> get pendingSaves =>
      List<Future<void>>.unmodifiable(_pendingSaves);

  /// Dismisses the recorded save error and notifies listeners.
  void clearWriteError() {
    if (_writeError == null) {
      return;
    }
    _writeError = null;
    notifyListeners();
  }

  int _nextSeq() {
    _sequence += 1;
    return _sequence;
  }

  static int _nextIdAbove(Iterable<FamilyTree> trees) {
    int highest = 0;
    final RegExp pattern = RegExp(r'^tree-(\d+)$');
    for (final FamilyTree tree in trees) {
      final RegExpMatch? match = pattern.firstMatch(tree.id.value);
      if (match == null) {
        continue;
      }
      final int? number = int.tryParse(match.group(1)!);
      if (number != null && number > highest) {
        highest = number;
      }
    }
    return highest + 1;
  }

  void _raiseNextId(Iterable<FamilyTree> trees) {
    final int candidate = _nextIdAbove(trees);
    if (candidate > _nextId) {
      _nextId = candidate;
    }
  }

  Future<void> _enqueue(Future<void> Function() task) {
    final Future<void> next = _queueTail.then((_) => task());
    _queueTail = next.then<void>((_) {}, onError: (Object _) {});
    _pendingSaves.add(_queueTail);
    return next;
  }

  /// Waits for all queued repository operations, then throws the recorded
  /// [writeError] if a save failed.
  Future<void> flush() async {
    await _queueTail;
    final Object? error = _writeError;
    if (error != null) {
      throw error;
    }
  }

  /// Creates a new tree from [name] only and makes it active.
  ///
  /// Notifies listeners after the catalog changed and returns the new tree.
  /// Blank names throw [ArgumentError] without changing state or notifying.
  FamilyTree createTree(String name) {
    final LocalTreeCreation creation = _catalog.createTree(
      name: name,
      id: FamilyTreeId('tree-$_nextId'),
    );
    _nextId += 1;
    _catalog = creation.catalog;
    notifyListeners();
    final FamilyRepository? repository = _repository;
    if (repository == null) {
      _lastPersisted[creation.tree.id] = creation.tree;
      return creation.tree;
    }
    final FamilyTreeId id = creation.tree.id;
    final int seq = _nextSeq();
    _latestOpSeq[id] = seq;
    unawaited(
      _enqueue(() async {
        try {
          await repository.saveTree(creation.tree);
          _lastPersisted[id] = creation.tree;
        } catch (error) {
          if (_writeError == null) {
            _writeError = error;
          }
          if (_latestOpSeq[id] == seq) {
            _lastPersisted.remove(id);
            if (_catalog.contains(id)) {
              _catalog = _catalog.removeTree(id);
            }
          }
          notifyListeners();
        }
      }),
    );
    return creation.tree;
  }

  /// Selects the tree identified by [id] without mixing it with any other.
  ///
  /// Returns `true` when the active tree changed and listeners were notified,
  /// `false` when [id] was already active, and throws [ArgumentError] for an
  /// unknown identifier.
  bool selectTree(FamilyTreeId id) {
    final LocalTreeCatalog next = _catalog.switchActive(id);
    if (identical(next, _catalog)) {
      return false;
    }
    _catalog = next;
    notifyListeners();
    return true;
  }

  /// Reloads the catalog from the backing repository, preserving the active
  /// selection when it still exists. Runs through the FIFO queue after any
  /// pending saves and throws [TreesLoadException] when a listed tree is
  /// missing.
  Future<void> reloadFromRepository() {
    final FamilyRepository? repository = _repository;
    if (repository == null) {
      return Future<void>.value();
    }
    return _enqueue(() async {
      final List<FamilyTreeId> ids = await repository.listTreeIds();
      final List<FamilyTree> trees = <FamilyTree>[];
      for (final FamilyTreeId id in ids) {
        final FamilyTree? tree = await repository.loadTree(id);
        if (tree == null) {
          throw TreesLoadException(id);
        }
        trees.add(tree);
      }
      final FamilyTreeId? preferred =
          (activeTreeId != null && trees.any((t) => t.id == activeTreeId))
          ? activeTreeId
          : null;
      _catalog = trees.isEmpty
          ? LocalTreeCatalog.empty()
          : LocalTreeCatalog.fromTrees(trees, activeTreeId: preferred);
      _lastPersisted
        ..clear()
        ..addAll(<FamilyTreeId, FamilyTree>{
          for (final FamilyTree tree in trees) tree.id: tree,
        });
      _raiseNextId(trees);
      notifyListeners();
    });
  }

  /// Removes one tree from the catalog and its persisted rows.
  ///
  /// The delete is queued after earlier saves; later updates for the same id
  /// are blocked while it is pending. The tree is removed from the catalog
  /// only after the repository delete succeeds, and the returned future throws
  /// on failure without changing the catalog or [writeError].
  Future<void> deleteTree(FamilyTreeId id) {
    if (!_catalog.contains(id) || _deletingIds.contains(id)) {
      return Future<void>.error(
        ArgumentError.value(id.value, 'id', 'tree is not in the catalog'),
      );
    }
    final FamilyRepository? repository = _repository;
    if (repository == null) {
      _catalog = _catalog.removeTree(id);
      _lastPersisted.remove(id);
      notifyListeners();
      return Future<void>.value();
    }
    final int seq = _nextSeq();
    _latestOpSeq[id] = seq;
    _deletingIds.add(id);
    return _enqueue(() async {
      try {
        await repository.deleteTree(id);
      } catch (_) {
        _deletingIds.remove(id);
        rethrow;
      }
      _deletingIds.remove(id);
      if (_catalog.contains(id)) {
        _catalog = _catalog.removeTree(id);
      }
      _lastPersisted.remove(id);
      notifyListeners();
    });
  }

  /// Replaces one stored tree with an edited tree of the same identity.
  ///
  /// Notifies listeners only when data changed. Other trees and the active
  /// selection are untouched. Throws [ArgumentError] for an unknown tree id.
  /// Returns `false` without changes while a delete is pending for the id.
  bool updateTree(FamilyTree tree) {
    if (_deletingIds.contains(tree.id)) {
      return false;
    }
    final LocalTreeCatalog next = _catalog.replaceTree(tree);
    if (identical(next, _catalog)) {
      return false;
    }
    _catalog = next;
    notifyListeners();
    final FamilyRepository? repository = _repository;
    if (repository == null) {
      _lastPersisted[tree.id] = tree;
      return true;
    }
    final FamilyTreeId id = tree.id;
    final int seq = _nextSeq();
    _latestOpSeq[id] = seq;
    unawaited(
      _enqueue(() async {
        try {
          await repository.saveTree(tree);
          _lastPersisted[id] = tree;
        } catch (error) {
          if (_writeError == null) {
            _writeError = error;
          }
          if (_latestOpSeq[id] == seq) {
            final FamilyTree? previous = _lastPersisted[id];
            if (previous == null) {
              if (_catalog.contains(id)) {
                _catalog = _catalog.removeTree(id);
              }
            } else if (_catalog.contains(id)) {
              _catalog = _catalog.replaceTree(previous);
            }
          }
          notifyListeners();
        }
      }),
    );
    return true;
  }
}
