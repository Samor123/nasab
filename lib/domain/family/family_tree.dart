import '../validation/graph_validator.dart';
import 'parent_link.dart';
import 'person.dart';
import 'union_period.dart';

/// Stable identifier of one family tree.
class FamilyTreeId {
  FamilyTreeId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is FamilyTreeId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'FamilyTreeId($value)';
}

/// Result of an attempted immutable edit on a [FamilyTree].
sealed class FamilyTreeChange {
  const FamilyTreeChange();
}

/// Accepted edit returning the new tree. The previous tree is unchanged.
final class FamilyTreeChanged extends FamilyTreeChange {
  const FamilyTreeChanged(this.tree);

  final FamilyTree tree;
}

/// Rejected edit with the integrity issues found in the candidate graph.
final class FamilyTreeRejected extends FamilyTreeChange {
  FamilyTreeRejected(List<GraphIssue> issues)
    : issues = List<GraphIssue>.unmodifiable(issues);

  final List<GraphIssue> issues;
}

/// One family tree aggregate: local identities, parent links and unions.
///
/// A [FamilyTree] is immutable and is always valid. Edits return a
/// [FamilyTreeChange]: either a new validated tree or the issues that rejected
/// the change, leaving this tree untouched. There is no cross-tree reference:
/// every [PersonId] and [UnionId] is resolved inside this tree only.
class FamilyTree {
  FamilyTree._({
    required this.id,
    required this.name,
    required this.ownerId,
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
  }) : people = List<Person>.unmodifiable(people),
       parentLinks = List<ParentLink>.unmodifiable(parentLinks),
       unions = List<UnionPeriod>.unmodifiable(unions),
       _peopleById = Map<PersonId, Person>.unmodifiable(<PersonId, Person>{
         for (final Person person in people) person.id: person,
       });

  /// Builds a validated tree from stored parts.
  ///
  /// Throws [FamilyGraphException] when the parts violate any graph invariant.
  factory FamilyTree.fromParts({
    required FamilyTreeId id,
    required String name,
    PersonId? ownerId,
    List<Person> people = const <Person>[],
    List<ParentLink> parentLinks = const <ParentLink>[],
    List<UnionPeriod> unions = const <UnionPeriod>[],
  }) {
    final String checkedName = _validateTreeName(name);
    final GraphValidationResult result = const GraphValidator().validate(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
    );
    if (!result.isValid) {
      throw FamilyGraphException(result.issues);
    }
    return FamilyTree._(
      id: id,
      name: checkedName,
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
    );
  }

  /// Creates an empty tree with only its identity and name.
  factory FamilyTree.create({
    required FamilyTreeId id,
    required String name,
    PersonId? ownerId,
  }) {
    return FamilyTree.fromParts(id: id, name: name, ownerId: ownerId);
  }

  final FamilyTreeId id;

  /// Tree name exactly as entered.
  final String name;

  /// Owner person card when chosen; must be a person in this tree.
  final PersonId? ownerId;

  final List<Person> people;
  final List<ParentLink> parentLinks;
  final List<UnionPeriod> unions;
  final Map<PersonId, Person> _peopleById;

  Person? personById(PersonId personId) => _peopleById[personId];

  bool hasPerson(PersonId personId) => _peopleById.containsKey(personId);

  List<ParentLink> parentLinksOfChild(PersonId childId) => parentLinks
      .where((ParentLink link) => link.childId == childId)
      .toList(growable: false);

  List<ParentLink> parentLinksOfParent(PersonId parentId) => parentLinks
      .where((ParentLink link) => link.parentId == parentId)
      .toList(growable: false);

  List<UnionPeriod> unionsOf(PersonId personId) => unions
      .where((UnionPeriod union) => union.involves(personId))
      .toList(growable: false);

  /// Adds a person if their id is not already used in this tree.
  FamilyTreeChange tryAddPerson(Person person) {
    return _apply(
      ownerId: ownerId,
      people: <Person>[...people, person],
      parentLinks: parentLinks,
      unions: unions,
    );
  }

  /// Adds a parent link if it keeps the graph valid.
  ///
  /// A conflicting second confirmed biological parent for the same role is
  /// rejected; the same claim can be recorded with
  /// [ParentLinkStatus.underReview] and will not be used for lineage.
  FamilyTreeChange tryAddParentLink(ParentLink link) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: <ParentLink>[...parentLinks, link],
      unions: unions,
    );
  }

  /// Adds a union record if both parties are in this tree and it is valid.
  FamilyTreeChange tryAddUnion(UnionPeriod union) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: <UnionPeriod>[...unions, union],
    );
  }

  /// Merges [duplicateId] into [keepId] without ever corrupting the graph.
  ///
  /// Links and unions that reference the duplicate are rewritten to the kept
  /// person, exact duplicate parent links are collapsed and the owner card is
  /// moved when needed. The candidate graph is validated afterwards, so
  /// merging an ancestor with a descendant, merging two parties of one union
  /// or introducing a parent role conflict is rejected and this tree stays
  /// unchanged. [mergedPerson] optionally supplies the surviving profile and
  /// must keep [keepId].
  FamilyTreeChange tryMergePeople({
    required PersonId keepId,
    required PersonId duplicateId,
    Person? mergedPerson,
  }) {
    if (mergedPerson != null && mergedPerson.id != keepId) {
      throw ArgumentError.value(
        mergedPerson.id.value,
        'mergedPerson',
        'Merged person must keep the id "${keepId.value}"',
      );
    }
    if (keepId == duplicateId) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.selfMerge,
          message: 'Cannot merge person "${keepId.value}" with themselves',
          personIds: <PersonId>[keepId],
        ),
      ]);
    }
    final Person? keepPerson = personById(keepId);
    final Person? duplicatePerson = personById(duplicateId);
    final List<PersonId> missing = <PersonId>[
      if (keepPerson == null) keepId,
      if (duplicatePerson == null) duplicateId,
    ];
    if (missing.isNotEmpty) {
      return FamilyTreeRejected(<GraphIssue>[
        for (final PersonId id in missing)
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message: 'Person "${id.value}" is not in this tree',
            personIds: <PersonId>[id],
          ),
      ]);
    }

    final Person survivor = mergedPerson ?? keepPerson!;
    final List<Person> mergedPeople = <Person>[
      for (final Person person in people)
        if (person.id == keepId)
          survivor
        else if (person.id != duplicateId)
          person,
    ];

    final List<ParentLink> rewrittenLinks = <ParentLink>[];
    final Set<
      (PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)
    >
    seenLinks =
        <(PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)>{};
    for (final ParentLink link in parentLinks) {
      final ParentLink rewritten = ParentLink(
        parentId: link.parentId == duplicateId ? keepId : link.parentId,
        childId: link.childId == duplicateId ? keepId : link.childId,
        role: link.role,
        type: link.type,
        status: link.status,
      );
      final (PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)
      key = (
        rewritten.parentId,
        rewritten.childId,
        rewritten.role,
        rewritten.type,
        rewritten.status,
      );
      if (seenLinks.add(key)) {
        rewrittenLinks.add(rewritten);
      }
    }

    final List<UnionPeriod> rewrittenUnions = <UnionPeriod>[
      for (final UnionPeriod union in unions)
        _rewriteUnion(union, keepId, duplicateId),
    ];

    return _apply(
      ownerId: ownerId == duplicateId ? keepId : ownerId,
      people: mergedPeople,
      parentLinks: rewrittenLinks,
      unions: rewrittenUnions,
    );
  }

  FamilyTreeChange _apply({
    required PersonId? ownerId,
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
  }) {
    final GraphValidationResult result = const GraphValidator().validate(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
    );
    if (!result.isValid) {
      return FamilyTreeRejected(result.issues);
    }
    return FamilyTreeChanged(
      FamilyTree._(
        id: id,
        name: name,
        ownerId: ownerId,
        people: people,
        parentLinks: parentLinks,
        unions: unions,
      ),
    );
  }
}

UnionPeriod _rewriteUnion(
  UnionPeriod union,
  PersonId keepId,
  PersonId duplicateId,
) {
  final PersonId personAId = union.personAId == duplicateId
      ? keepId
      : union.personAId;
  final PersonId personBId = union.personBId == duplicateId
      ? keepId
      : union.personBId;
  if (personAId == union.personAId && personBId == union.personBId) {
    return union;
  }
  return UnionPeriod(
    id: union.id,
    personAId: personAId,
    personBId: personBId,
    state: union.state,
    start: union.start,
    end: union.end,
  );
}

String _validateIdentifier(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', 'identifier must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      'identifier must not have leading or trailing whitespace',
    );
  }
  return value;
}

String _validateTreeName(String name) {
  if (name.trim().isEmpty) {
    throw ArgumentError.value(name, 'name', 'tree name must not be blank');
  }
  return name;
}
