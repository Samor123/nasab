import 'package:material_ui/material_ui.dart';

import '../../../application/family/local_tree_catalog.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/ports/family_repository.dart';

/// Notifies the app shell when the local tree catalog changes.
///
/// The controller owns the current immutable [LocalTreeCatalog] for the
/// session and exposes creating a tree by name only, switching the active tree
/// by identity and replacing tree data without touching any other tree.
class LocalTreesController extends ChangeNotifier {
  final FamilyRepository? _repository;

  /// Repository backing this controller, if any.
  FamilyRepository? get repository => _repository;
  final List<Future<void>> _pendingSaves = <Future<void>>[];

  LocalTreesController({LocalTreeCatalog? initial, this._repository})
    : _catalog = initial ?? LocalTreeCatalog.empty();

  static Future<LocalTreesController> load({
    required FamilyRepository repository,
  }) async {
    final List<FamilyTreeId> ids = await repository.listTreeIds();
    final List<FamilyTree> trees = <FamilyTree>[];
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await repository.loadTree(id);
      if (tree != null) {
        trees.add(tree);
      }
    }
    final LocalTreeCatalog catalog = trees.isEmpty
        ? LocalTreeCatalog.empty()
        : LocalTreeCatalog.fromTrees(trees);
    return LocalTreesController(initial: catalog, repository: repository);
  }

  LocalTreeCatalog _catalog;

  LocalTreeCatalog get catalog => _catalog;

  /// Local trees in creation order.
  List<FamilyTree> get trees => _catalog.trees;

  FamilyTreeId? get activeTreeId => _catalog.activeTreeId;

  FamilyTree? get activeTree => _catalog.activeTree;

  bool get hasTrees => _catalog.isNotEmpty;

  bool get isEmpty => _catalog.isEmpty;

  FamilyTree? treeById(FamilyTreeId id) => _catalog.treeById(id);

  /// Futures for repository writes scheduled by this controller.
  List<Future<void>> get pendingSaves =>
      List<Future<void>>.unmodifiable(_pendingSaves);

  /// Waits for all scheduled repository writes to finish.
  Future<void> flush() async {
    final List<Future<void>> pending = List<Future<void>>.from(_pendingSaves);
    _pendingSaves.clear();
    await Future.wait(pending);
  }

  /// Creates a new tree from [name] only and makes it active.
  ///
  /// Notifies listeners after the catalog changed and returns the new tree.
  /// Blank names throw [ArgumentError] without changing state or notifying.
  FamilyTree createTree(String name) {
    final LocalTreeCreation creation = _catalog.createTree(name: name);
    _catalog = creation.catalog;
    notifyListeners();
    final FamilyRepository? repository = _repository;
    if (repository != null) {
      _pendingSaves.add(repository.saveTree(creation.tree));
    }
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
  /// selection when it still exists.
  Future<void> reloadFromRepository() async {
    final FamilyRepository? repository = _repository;
    if (repository == null) {
      return;
    }
    final List<FamilyTreeId> ids = await repository.listTreeIds();
    final List<FamilyTree> trees = <FamilyTree>[];
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await repository.loadTree(id);
      if (tree != null) {
        trees.add(tree);
      }
    }
    final FamilyTreeId? preferred = (activeTreeId != null &&
            trees.any((t) => t.id == activeTreeId))
        ? activeTreeId
        : null;
    _catalog = trees.isEmpty
        ? LocalTreeCatalog.empty()
        : LocalTreeCatalog.fromTrees(trees, activeTreeId: preferred);
    notifyListeners();
  }

  /// Removes one tree from the catalog and its persisted rows.
  ///
  /// The active selection moves to another tree (or becomes empty) when the
  /// removed tree was active. Media referenced by the removed tree is not
  /// touched here; callers that own a [MediaStore] should release those refs.
  Future<void> deleteTree(FamilyTreeId id) async {
    _catalog = _catalog.removeTree(id);
    notifyListeners();
    final FamilyRepository? repository = _repository;
    if (repository != null) {
      await repository.deleteTree(id);
    }
  }

  /// Replaces one stored tree with an edited tree of the same identity.
  ///
  /// Notifies listeners only when data changed. Other trees and the active
  /// selection are untouched. Throws [ArgumentError] for an unknown tree id.
  bool updateTree(FamilyTree tree) {
    final LocalTreeCatalog next = _catalog.replaceTree(tree);
    if (identical(next, _catalog)) {
      return false;
    }
    _catalog = next;
    notifyListeners();
    final FamilyRepository? repository = _repository;
    if (repository != null) {
      _pendingSaves.add(repository.saveTree(tree));
    }
    return true;
  }
}
