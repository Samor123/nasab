import '../family/family_tree.dart';

/// Contract for persisting and loading family trees.
///
/// Implementations live in the data layer. The domain never depends on storage
/// details, encryption or SQL.
abstract class FamilyRepository {
  /// Loads a tree by id, or null when no persisted tree exists.
  ///
  /// A persisted tree that fails integrity validation throws
  /// [FamilyGraphException] (or a storage-specific error) instead of
  /// returning a partially loaded aggregate.
  Future<FamilyTree?> loadTree(FamilyTreeId id);

  /// Persists [tree], replacing any previously stored tree with the same id.
  Future<void> saveTree(FamilyTree tree);

  /// Returns the ids of all persisted trees, in an unspecified order.
  Future<List<FamilyTreeId>> listTreeIds();

  /// Removes a persisted tree and all of its rows.
  Future<void> deleteTree(FamilyTreeId id);
}
