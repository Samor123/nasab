import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';

/// Result of adding one tree to a [LocalTreeCatalog].
///
/// The returned [catalog] is a new immutable value that contains [tree] and
/// makes it active; the previous catalog stays untouched.
final class LocalTreeCreation {
  const LocalTreeCreation({required this.catalog, required this.tree});

  final LocalTreeCatalog catalog;
  final FamilyTree tree;
}

/// Immutable in-memory catalog of several local family trees.
///
/// Trees are identified by their unique [FamilyTreeId], never by their display
/// name, so two trees with the same name remain separate entries and switching
/// between them can never mix their people, links, claims or view state. Every
/// tree is created from a name only; creating one generates a fresh identifier
/// that is independent of the entered name and does not require an owner card.
///
/// Persistence belongs to the storage items (N24–N28); this catalog keeps the
/// session model only and contains no Flutter or storage dependency.
class LocalTreeCatalog {
  LocalTreeCatalog._(List<FamilyTree> trees, this.activeTreeId)
    : trees = List<FamilyTree>.unmodifiable(trees),
      _byId = Map<FamilyTreeId, FamilyTree>.unmodifiable(
        <FamilyTreeId, FamilyTree>{
          for (final FamilyTree tree in trees) tree.id: tree,
        },
      );

  /// Catalog with no trees and no active tree.
  factory LocalTreeCatalog.empty() =>
      LocalTreeCatalog._(const <FamilyTree>[], null);

  /// Builds a catalog from existing trees, preserving their given order.
  ///
  /// Throws [ArgumentError] when two trees share an identifier, when the
  /// catalog is empty yet names an active tree, or when [activeTreeId] is not
  /// one of [trees]. Without [activeTreeId] the first tree is active.
  factory LocalTreeCatalog.fromTrees(
    Iterable<FamilyTree> trees, {
    FamilyTreeId? activeTreeId,
  }) {
    final List<FamilyTree> list = List<FamilyTree>.of(trees);
    final Set<FamilyTreeId> ids = <FamilyTreeId>{};
    for (final FamilyTree tree in list) {
      if (!ids.add(tree.id)) {
        throw ArgumentError.value(
          tree.id.value,
          'trees',
          'duplicate tree id in catalog',
        );
      }
    }
    if (list.isEmpty) {
      if (activeTreeId != null) {
        throw ArgumentError.value(
          activeTreeId.value,
          'activeTreeId',
          'an empty catalog cannot have an active tree',
        );
      }
      return LocalTreeCatalog._(const <FamilyTree>[], null);
    }
    final FamilyTreeId resolved = activeTreeId ?? list.first.id;
    if (!ids.contains(resolved)) {
      throw ArgumentError.value(
        resolved.value,
        'activeTreeId',
        'active tree is not in the catalog',
      );
    }
    return LocalTreeCatalog._(list, resolved);
  }

  /// Trees in creation order. The list is immutable.
  final List<FamilyTree> trees;

  /// Identifier of the currently selected tree, or `null` when empty.
  final FamilyTreeId? activeTreeId;

  final Map<FamilyTreeId, FamilyTree> _byId;

  int get length => trees.length;

  bool get isEmpty => trees.isEmpty;

  bool get isNotEmpty => trees.isNotEmpty;

  bool contains(FamilyTreeId id) => _byId.containsKey(id);

  FamilyTree? treeById(FamilyTreeId id) => _byId[id];

  /// The currently selected tree, or `null` when the catalog is empty.
  FamilyTree? get activeTree {
    final FamilyTreeId? id = activeTreeId;
    return id == null ? null : _byId[id];
  }

  /// Creates a new tree from [name] only and makes it active.
  ///
  /// Outer whitespace is trimmed and blank names are rejected with
  /// [ArgumentError]; Arabic and Persian text is preserved as entered. When
  /// [id] is omitted a fresh identifier (`tree-1`, `tree-2`, …) is allocated
  /// independently of [name], so duplicate names stay distinct. Passing an
  /// existing [id] is rejected.
  LocalTreeCreation createTree({
    required String name,
    FamilyTreeId? id,
    PersonId? ownerId,
  }) {
    final String normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'tree name must not be blank');
    }
    final FamilyTreeId resolvedId = id ?? _nextTreeId();
    if (_byId.containsKey(resolvedId)) {
      throw ArgumentError.value(
        resolvedId.value,
        'id',
        'a tree with this id already exists',
      );
    }
    final FamilyTree tree = FamilyTree.create(
      id: resolvedId,
      name: normalizedName,
      ownerId: ownerId,
    );
    return LocalTreeCreation(
      catalog: LocalTreeCatalog._(<FamilyTree>[...trees, tree], resolvedId),
      tree: tree,
    );
  }

  /// Returns a catalog whose active tree is [id].
  ///
  /// Returns the same instance when [id] is already active and throws
  /// [ArgumentError] for an unknown identifier. Every tree keeps its own
  /// identity and data; switching changes only which tree is selected.
  LocalTreeCatalog switchActive(FamilyTreeId id) {
    if (!_byId.containsKey(id)) {
      throw ArgumentError.value(id.value, 'id', 'tree is not in the catalog');
    }
    if (activeTreeId == id) {
      return this;
    }
    return LocalTreeCatalog._(trees, id);
  }

  /// Replaces the stored tree that has the same identifier as [tree].
  ///
  /// The position in the catalog and the active selection are preserved, and
  /// no other tree is modified. Throws [ArgumentError] for an unknown tree
  /// identifier. Returns the same instance when [tree] is already stored.
  LocalTreeCatalog replaceTree(FamilyTree tree) {
    if (!_byId.containsKey(tree.id)) {
      throw ArgumentError.value(
        tree.id.value,
        'tree',
        'tree is not in the catalog',
      );
    }
    final FamilyTree existing = _byId[tree.id]!;
    if (identical(existing, tree)) {
      return this;
    }
    final List<FamilyTree> updated = <FamilyTree>[
      for (final FamilyTree item in trees) item.id == tree.id ? tree : item,
    ];
    return LocalTreeCatalog._(updated, activeTreeId);
  }

  /// Returns a catalog with [id] removed.
  ///
  /// The active selection moves to the first remaining tree when the removed
  /// tree was active, or becomes `null` when the catalog becomes empty. Throws
  /// [ArgumentError] for an unknown identifier.
  LocalTreeCatalog removeTree(FamilyTreeId id) {
    if (!_byId.containsKey(id)) {
      throw ArgumentError.value(id.value, 'id', 'tree is not in the catalog');
    }
    final List<FamilyTree> remaining = <FamilyTree>[
      for (final FamilyTree tree in trees)
        if (tree.id != id) tree,
    ];
    FamilyTreeId? nextActive = activeTreeId;
    if (nextActive == id) {
      nextActive = remaining.isEmpty ? null : remaining.first.id;
    }
    return LocalTreeCatalog._(remaining, nextActive);
  }

  FamilyTreeId _nextTreeId() {
    int index = 1;
    while (_byId.containsKey(FamilyTreeId('tree-$index'))) {
      index++;
    }
    return FamilyTreeId('tree-$index');
  }
}
