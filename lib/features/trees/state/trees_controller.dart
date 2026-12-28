import 'package:material_ui/material_ui.dart';

import '../../../application/family/local_tree_catalog.dart';
import '../../../domain/family/family_tree.dart';

/// Notifies the app shell when the local tree catalog changes.
///
/// The controller owns the current immutable [LocalTreeCatalog] for the
/// session and exposes creating a tree by name only, switching the active tree
/// by identity and replacing tree data without touching any other tree.
class LocalTreesController extends ChangeNotifier {
  LocalTreesController({LocalTreeCatalog? initial})
    : _catalog = initial ?? LocalTreeCatalog.empty();

  LocalTreeCatalog _catalog;

  LocalTreeCatalog get catalog => _catalog;

  /// Local trees in creation order.
  List<FamilyTree> get trees => _catalog.trees;

  FamilyTreeId? get activeTreeId => _catalog.activeTreeId;

  FamilyTree? get activeTree => _catalog.activeTree;

  bool get hasTrees => _catalog.isNotEmpty;

  bool get isEmpty => _catalog.isEmpty;

  FamilyTree? treeById(FamilyTreeId id) => _catalog.treeById(id);

  /// Creates a new tree from [name] only and makes it active.
  ///
  /// Notifies listeners after the catalog changed and returns the new tree.
  /// Blank names throw [ArgumentError] without changing state or notifying.
  FamilyTree createTree(String name) {
    final LocalTreeCreation creation = _catalog.createTree(name: name);
    _catalog = creation.catalog;
    notifyListeners();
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
    return true;
  }
}
