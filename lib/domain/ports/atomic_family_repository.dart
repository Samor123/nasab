import '../family/family_tree.dart';

/// Optional repository capability for writing several trees in one atomic
/// transaction (all saved or none).
abstract class AtomicFamilyRepository {
  Future<void> saveTreesAtomically(List<FamilyTree> trees);
}
