import '../family/family_tree.dart';
import '../validation/graph_validator.dart';
import '../validation/mahram_gate.dart';
import 'backup_errors.dart';

/// Pre-write forbidden-union gate for restored trees.
///
/// It runs the single full [MahramGate] (all 23 categories, no >100 or
/// deceased bypass) on every recorded union of the active tree. Merge records
/// are flat deltas without nested trees; any split revalidates the resulting
/// candidate strictly through [FamilyTree.trySplitPerson] before accepting it.
/// The stored tree is never mutated.
class ForbiddenUnionGate {
  const ForbiddenUnionGate();

  void validateTrees(Iterable<FamilyTree> trees) {
    for (final FamilyTree tree in trees) {
      validateTree(tree);
    }
  }

  void validateTree(FamilyTree tree) {
    final List<GraphIssue> issues = const MahramGate().audit(
      people: tree.people,
      parentLinks: tree.parentLinks,
      unions: tree.unions,
      breastfeedingLinks: tree.breastfeedingLinks,
      claims: tree.claims,
    );
    if (issues.isNotEmpty) {
      throw BackupValidationException(
        BackupValidationKind.forbiddenUnion,
        treeId: tree.id.value,
      );
    }
  }
}
