import 'breastfeeding_link.dart';
import 'claim.dart';
import 'duplicate_suspicion.dart';
import 'family_tree.dart';
import 'parent_link.dart';
import 'person.dart';
import 'union_period.dart';

/// Record of one successful [FamilyTree.tryMergePeople] operation.
///
/// The record stores a flat delta (the original duplicate profile and the
/// records that belonged to it) instead of a nested snapshot tree. Splitting
/// starts from the current tree, restores the duplicate and moves back only
/// the records that originated from it while keeping all later edits.
class MergeRecord {
  MergeRecord._({
    required this.keptPersonId,
    required this.duplicatePersonId,
    required this.duplicatePerson,
    required List<ParentLink> duplicateOnlyParentLinks,
    required List<ParentLink> sharedParentLinks,
    required List<UnionPeriod> duplicateUnions,
    required List<BreastfeedingLink> duplicateOnlyBreastfeedingLinks,
    required List<BreastfeedingLink> sharedBreastfeedingLinks,
    required List<RelationClaim> duplicateClaims,
    required List<DuplicateSuspicion> duplicateSuspicions,
    required this.duplicateWasOwner,
    this._legacyPreviousTree,
  }) : duplicateOnlyParentLinks = List<ParentLink>.unmodifiable(
         duplicateOnlyParentLinks,
       ),
       sharedParentLinks = List<ParentLink>.unmodifiable(sharedParentLinks),
       duplicateUnions = List<UnionPeriod>.unmodifiable(duplicateUnions),
       duplicateOnlyBreastfeedingLinks = List<BreastfeedingLink>.unmodifiable(
         duplicateOnlyBreastfeedingLinks,
       ),
       sharedBreastfeedingLinks = List<BreastfeedingLink>.unmodifiable(
         sharedBreastfeedingLinks,
       ),
       duplicateClaims = List<RelationClaim>.unmodifiable(duplicateClaims),
       duplicateSuspicions = List<DuplicateSuspicion>.unmodifiable(
         duplicateSuspicions,
       );

  /// Backwards-compatible constructor. Passing [previousTree] derives the flat
  /// delta from the legacy snapshot without retaining the nested tree.
  factory MergeRecord({
    required PersonId keptPersonId,
    required PersonId duplicatePersonId,
    FamilyTree? previousTree,
    Person? duplicatePerson,
    List<ParentLink> duplicateOnlyParentLinks = const <ParentLink>[],
    List<ParentLink> sharedParentLinks = const <ParentLink>[],
    List<UnionPeriod> duplicateUnions = const <UnionPeriod>[],
    List<BreastfeedingLink> duplicateOnlyBreastfeedingLinks =
        const <BreastfeedingLink>[],
    List<BreastfeedingLink> sharedBreastfeedingLinks =
        const <BreastfeedingLink>[],
    List<RelationClaim> duplicateClaims = const <RelationClaim>[],
    List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
    bool duplicateWasOwner = false,
  }) {
    if (previousTree != null && duplicatePerson == null) {
      return MergeRecord.fromPreviousTree(
        previousTree: previousTree,
        keptPersonId: keptPersonId,
        duplicatePersonId: duplicatePersonId,
      );
    }
    if (duplicatePerson == null) {
      throw ArgumentError('duplicatePerson is required');
    }
    return MergeRecord._(
      keptPersonId: keptPersonId,
      duplicatePersonId: duplicatePersonId,
      duplicatePerson: duplicatePerson,
      duplicateOnlyParentLinks: duplicateOnlyParentLinks,
      sharedParentLinks: sharedParentLinks,
      duplicateUnions: duplicateUnions,
      duplicateOnlyBreastfeedingLinks: duplicateOnlyBreastfeedingLinks,
      sharedBreastfeedingLinks: sharedBreastfeedingLinks,
      duplicateClaims: duplicateClaims,
      duplicateSuspicions: duplicateSuspicions,
      duplicateWasOwner: duplicateWasOwner,
      legacyPreviousTree: previousTree,
    );
  }

  /// Converts a legacy merge record carrying a full pre-merge tree into a flat
  /// delta. Used when reading old backups (v1-v3) and old constructor inputs.
  factory MergeRecord.fromPreviousTree({
    required FamilyTree previousTree,
    required PersonId keptPersonId,
    required PersonId duplicatePersonId,
  }) {
    final Person? duplicate = previousTree.personById(duplicatePersonId);
    if (duplicate == null) {
      throw ArgumentError(
        'Legacy merge record duplicate "${duplicatePersonId.value}" is missing',
      );
    }
    final List<ParentLink> duplicateOnlyLinks = <ParentLink>[];
    final List<ParentLink> sharedLinks = <ParentLink>[];
    for (final ParentLink link in previousTree.parentLinks) {
      if (link.parentId != duplicatePersonId &&
          link.childId != duplicatePersonId) {
        continue;
      }
      final ParentLink rewritten = ParentLink(
        parentId: link.parentId == duplicatePersonId
            ? keptPersonId
            : link.parentId,
        childId: link.childId == duplicatePersonId
            ? keptPersonId
            : link.childId,
        role: link.role,
        type: link.type,
        status: link.status,
      );
      if (rewritten.parentId == rewritten.childId) {
        continue;
      }
      final bool shared = previousTree.parentLinks.any(
        (ParentLink existing) => existing == rewritten,
      );
      if (shared) {
        sharedLinks.add(link);
      } else {
        duplicateOnlyLinks.add(link);
      }
    }
    final List<UnionPeriod> duplicateUnions = <UnionPeriod>[];
    for (final UnionPeriod union in previousTree.unions) {
      if (!union.involves(duplicatePersonId)) continue;
      final bool becomesSelf =
          (union.personAId == duplicatePersonId &&
              union.personBId == keptPersonId) ||
          (union.personBId == duplicatePersonId &&
              union.personAId == keptPersonId);
      if (becomesSelf) continue;
      duplicateUnions.add(union);
    }
    final List<BreastfeedingLink> duplicateBreastfeedingOnly =
        <BreastfeedingLink>[];
    final List<BreastfeedingLink> sharedBreastfeeding = <BreastfeedingLink>[];
    for (final BreastfeedingLink link in previousTree.breastfeedingLinks) {
      if (link.childId != duplicatePersonId &&
          link.wetNurseId != duplicatePersonId &&
          link.wetNurseHusbandId != duplicatePersonId) {
        continue;
      }
      final PersonId childId = link.childId == duplicatePersonId
          ? keptPersonId
          : link.childId;
      final PersonId nurseId = link.wetNurseId == duplicatePersonId
          ? keptPersonId
          : link.wetNurseId;
      final PersonId? fatherId = link.wetNurseHusbandId == duplicatePersonId
          ? keptPersonId
          : link.wetNurseHusbandId;
      if (childId == nurseId ||
          (fatherId != null && (fatherId == childId || fatherId == nurseId))) {
        continue;
      }
      final BreastfeedingLink rewritten = BreastfeedingLink(
        childId: childId,
        wetNurseId: nurseId,
        wetNurseHusbandId: fatherId,
      );
      final bool shared = previousTree.breastfeedingLinks.any(
        (BreastfeedingLink existing) =>
            existing.childId == rewritten.childId &&
            existing.wetNurseId == rewritten.wetNurseId,
      );
      if (shared) {
        sharedBreastfeeding.add(link);
      } else {
        duplicateBreastfeedingOnly.add(link);
      }
    }
    final List<RelationClaim> duplicateClaims = previousTree.claims
        .where(
          (RelationClaim claim) =>
              claim.subjectId == duplicatePersonId ||
              claim.relativeId == duplicatePersonId,
        )
        .toList();
    final List<DuplicateSuspicion> duplicateSuspicions = previousTree
        .duplicateSuspicions
        .where(
          (DuplicateSuspicion suspicion) =>
              suspicion.firstPersonId == duplicatePersonId ||
              suspicion.secondPersonId == duplicatePersonId,
        )
        .toList();
    return MergeRecord._(
      keptPersonId: keptPersonId,
      duplicatePersonId: duplicatePersonId,
      duplicatePerson: duplicate,
      duplicateOnlyParentLinks: duplicateOnlyLinks,
      sharedParentLinks: sharedLinks,
      duplicateUnions: duplicateUnions,
      duplicateOnlyBreastfeedingLinks: duplicateBreastfeedingOnly,
      sharedBreastfeedingLinks: sharedBreastfeeding,
      duplicateClaims: duplicateClaims,
      duplicateSuspicions: duplicateSuspicions,
      duplicateWasOwner: previousTree.ownerId == duplicatePersonId,
      legacyPreviousTree: previousTree,
    );
  }

  /// Surviving person identifier after the merge.
  final PersonId keptPersonId;

  /// Person identifier that was folded into [keptPersonId].
  final PersonId duplicatePersonId;

  /// Original profile snapshot of the duplicate person.
  final Person duplicatePerson;

  final List<ParentLink> duplicateOnlyParentLinks;
  final List<ParentLink> sharedParentLinks;
  final List<UnionPeriod> duplicateUnions;
  final List<BreastfeedingLink> duplicateOnlyBreastfeedingLinks;
  final List<BreastfeedingLink> sharedBreastfeedingLinks;
  final List<RelationClaim> duplicateClaims;
  final List<DuplicateSuspicion> duplicateSuspicions;
  final bool duplicateWasOwner;

  final FamilyTree? _legacyPreviousTree;

  /// Legacy compatibility getter; `null` for new flat records.
  FamilyTree? get previousTree => _legacyPreviousTree;

  Iterable<String> get referencedPhotoRefs sync* {
    final String? ref = duplicatePerson.photoRef;
    if (ref != null && ref.isNotEmpty) {
      yield ref;
    }
  }

  MergeRecord mapPhotoRef(String? Function(String ref) map) {
    final String? current = duplicatePerson.photoRef;
    final Person updated;
    if (current == null || current.isEmpty) {
      updated = duplicatePerson;
    } else {
      final String? mapped = map(current);
      updated = mapped == null || mapped.isEmpty
          ? duplicatePerson.copyWith(clearPhotoRef: true)
          : duplicatePerson.copyWith(photoRef: mapped);
    }
    if (identical(updated, duplicatePerson)) {
      return this;
    }
    return MergeRecord._(
      keptPersonId: keptPersonId,
      duplicatePersonId: duplicatePersonId,
      duplicatePerson: updated,
      duplicateOnlyParentLinks: duplicateOnlyParentLinks,
      sharedParentLinks: sharedParentLinks,
      duplicateUnions: duplicateUnions,
      duplicateOnlyBreastfeedingLinks: duplicateOnlyBreastfeedingLinks,
      sharedBreastfeedingLinks: sharedBreastfeedingLinks,
      duplicateClaims: duplicateClaims,
      duplicateSuspicions: duplicateSuspicions,
      duplicateWasOwner: duplicateWasOwner,
      legacyPreviousTree: _legacyPreviousTree,
    );
  }

  /// Rewrites any reference to [oldId] inside this delta to [newId] when an
  /// older merged person is folded into a newer survivor.
  MergeRecord rewritePersonId(PersonId oldId, PersonId newId) {
    if (oldId == newId) return this;
    PersonId map(PersonId id) => id == oldId ? newId : id;
    ParentLink mapLink(ParentLink link) => ParentLink(
      parentId: map(link.parentId),
      childId: map(link.childId),
      role: link.role,
      type: link.type,
      status: link.status,
    );
    UnionPeriod mapUnion(UnionPeriod union) {
      final PersonId personAId = map(union.personAId);
      final PersonId personBId = map(union.personBId);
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
        consummation: union.consummation,
        acknowledgedClaimIds: union.acknowledgedClaimIds,
      );
    }

    BreastfeedingLink mapBreastfeeding(BreastfeedingLink link) =>
        BreastfeedingLink(
          childId: map(link.childId),
          wetNurseId: map(link.wetNurseId),
          wetNurseHusbandId: link.wetNurseHusbandId == null
              ? null
              : map(link.wetNurseHusbandId!),
        );
    RelationClaim mapClaim(RelationClaim claim) => claim.copyWith(
      subjectId: map(claim.subjectId),
      relativeId: map(claim.relativeId),
    );
    DuplicateSuspicion mapSuspicion(DuplicateSuspicion suspicion) =>
        suspicion.copyWith(
          firstPersonId: map(suspicion.firstPersonId),
          secondPersonId: map(suspicion.secondPersonId),
        );
    return MergeRecord._(
      keptPersonId: keptPersonId == oldId ? newId : keptPersonId,
      duplicatePersonId: duplicatePersonId,
      duplicatePerson: duplicatePerson,
      duplicateOnlyParentLinks: duplicateOnlyParentLinks.map(mapLink).toList(),
      sharedParentLinks: sharedParentLinks.map(mapLink).toList(),
      duplicateUnions: duplicateUnions.map(mapUnion).toList(),
      duplicateOnlyBreastfeedingLinks: duplicateOnlyBreastfeedingLinks
          .map(mapBreastfeeding)
          .toList(),
      sharedBreastfeedingLinks: sharedBreastfeedingLinks
          .map(mapBreastfeeding)
          .toList(),
      duplicateClaims: duplicateClaims.map(mapClaim).toList(),
      duplicateSuspicions: duplicateSuspicions.map(mapSuspicion).toList(),
      duplicateWasOwner: duplicateWasOwner,
      legacyPreviousTree: _legacyPreviousTree,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MergeRecord &&
      other.keptPersonId == keptPersonId &&
      other.duplicatePersonId == duplicatePersonId &&
      other.duplicatePerson == duplicatePerson &&
      _listEquals(other.duplicateOnlyParentLinks, duplicateOnlyParentLinks) &&
      _listEquals(other.sharedParentLinks, sharedParentLinks) &&
      _listEquals(other.duplicateUnions, duplicateUnions) &&
      _listEquals(
        other.duplicateOnlyBreastfeedingLinks,
        duplicateOnlyBreastfeedingLinks,
      ) &&
      _listEquals(other.sharedBreastfeedingLinks, sharedBreastfeedingLinks) &&
      _listEquals(other.duplicateClaims, duplicateClaims) &&
      _listEquals(other.duplicateSuspicions, duplicateSuspicions) &&
      other.duplicateWasOwner == duplicateWasOwner;

  @override
  int get hashCode => Object.hash(
    keptPersonId,
    duplicatePersonId,
    duplicatePerson,
    Object.hashAll(duplicateOnlyParentLinks),
    Object.hashAll(sharedParentLinks),
    Object.hashAll(duplicateUnions),
    Object.hashAll(duplicateOnlyBreastfeedingLinks),
    Object.hashAll(sharedBreastfeedingLinks),
    Object.hashAll(duplicateClaims),
    Object.hashAll(duplicateSuspicions),
    duplicateWasOwner,
  );
}

bool _listEquals<T>(List<T> first, List<T> second) {
  if (identical(first, second)) return true;
  if (first.length != second.length) return false;
  for (int i = 0; i < first.length; i++) {
    if (first[i] != second[i]) return false;
  }
  return true;
}
