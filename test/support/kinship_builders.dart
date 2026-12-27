import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';

/// Builds a synthetic person with an explicit, optionally unknown sex.
Person testPerson(String id, {PersonSex? sex}) =>
    Person(id: PersonId(id), displayName: id, sex: sex);

/// Parent link that is confirmed biological unless a test overrides the type
/// or status to prove non-lineage links never create blood relations.
ParentLink testLink({
  required String parentId,
  required String childId,
  required ParentRole role,
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parentId),
  childId: PersonId(childId),
  role: role,
  type: type,
  status: status,
);

ParentLink fatherLink(
  String fatherId,
  String childId, {
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => testLink(
  parentId: fatherId,
  childId: childId,
  role: ParentRole.father,
  type: type,
  status: status,
);

ParentLink motherLink(
  String motherId,
  String childId, {
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => testLink(
  parentId: motherId,
  childId: childId,
  role: ParentRole.mother,
  type: type,
  status: status,
);

FamilyTree testTree({
  String id = 'synthetic',
  required List<Person> people,
  List<ParentLink> parentLinks = const <ParentLink>[],
}) => FamilyTree.fromParts(
  id: FamilyTreeId(id),
  name: id,
  people: people,
  parentLinks: parentLinks,
);

/// Unwraps an accepted immutable edit or fails the test with the issues.
FamilyTree acceptedTree(FamilyTreeChange change) {
  if (change is FamilyTreeChanged) {
    return change.tree;
  }
  final FamilyTreeRejected rejected = change as FamilyTreeRejected;
  throw StateError('Edit was rejected: ${rejected.issues.join(', ')}');
}
