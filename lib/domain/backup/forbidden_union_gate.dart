import '../family/family_tree.dart';
import '../family/person.dart';
import '../validation/graph_validator.dart';
import 'backup_errors.dart';

/// Pre-write forbidden-union gate for restored trees.
///
/// It calls the existing [GraphValidator.forbiddenUnionIssues] for every
/// recorded union without the small-tree cutoff, and evaluates with alive
/// copies so the deceased-partner skip cannot be abused by an archive. The
/// stored tree is never mutated. Full 23-rule mahram coverage remains T03.
class ForbiddenUnionGate {
  const ForbiddenUnionGate();

  void validateTrees(Iterable<FamilyTree> trees) {
    for (final FamilyTree tree in trees) {
      validateTree(tree);
    }
  }

  void validateTree(FamilyTree tree) {
    if (tree.unions.isEmpty) {
      return;
    }
    final List<Person> alivePeople = tree.people
        .map(
          (Person person) => person.lifeStatus == PersonLifeStatus.alive
              ? person
              : person.copyWith(lifeStatus: PersonLifeStatus.alive),
        )
        .toList(growable: false);
    const GraphValidator validator = GraphValidator();
    for (final union in tree.unions) {
      final issues = validator.forbiddenUnionIssues(
        people: alivePeople,
        parentLinks: tree.parentLinks,
        unions: tree.unions,
        candidateUnion: union,
      );
      if (issues.isNotEmpty) {
        throw BackupValidationException(
          BackupValidationKind.forbiddenUnion,
          treeId: tree.id.value,
        );
      }
    }
  }
}
