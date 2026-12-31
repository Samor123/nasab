import '../family/breastfeeding_link.dart';
import '../family/claim.dart';
import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'graph_validator.dart';

/// Stable machine-readable reason a candidate or recorded union is forbidden.
///
/// Values keep the closed table order of Plan §٤ and decision 0040; the UI maps
/// every value to a specific Arabic/English message and never reads the
/// English diagnostic text of [GraphIssue.message].
enum UnionForbiddenReason {
  lineageAscendant,
  lineageSiblings,
  lineageUncleAunt,
  lineageNephewNiece,
  breastfeedingKinship,
  spouseAscendant,
  stepdaughter,
  mothersHusband,
  sonsWife,
  stepson,
  fathersWife,
  daughtersHusband,
  twoSisters,
  womanAndAunt,
  fifthWife,
  womanSecondUnion,
  iddah,
  unionBeforeBirth,
  unionAfterDeath,
  unionEndBeforeBirth,
  unionEndAfterDeath,
  consummationStateConflict,
  temporalUnknown,
  claimContradiction,
}

/// One declared/under-review claim between the two parties of a candidate
/// union that contradicts a mahram prohibition if true.
class MahramClaimWarning {
  const MahramClaimWarning({
    required this.claimId,
    required this.subjectId,
    required this.relativeId,
  });

  final ClaimId claimId;
  final PersonId subjectId;
  final PersonId relativeId;

  @override
  bool operator ==(Object other) =>
      other is MahramClaimWarning &&
      other.claimId == claimId &&
      other.subjectId == subjectId &&
      other.relativeId == relativeId;

  @override
  int get hashCode => Object.hash(claimId, subjectId, relativeId);

  @override
  String toString() => 'MahramClaimWarning(${claimId.value})';
}

/// Result of checking one candidate union: blocking issues and advisory claim
/// warnings.
class MahramCheckResult {
  MahramCheckResult({
    Iterable<GraphIssue> issues = const <GraphIssue>[],
    Iterable<MahramClaimWarning> claimWarnings = const <MahramClaimWarning>[],
  }) : issues = List<GraphIssue>.unmodifiable(issues),
       claimWarnings = List<MahramClaimWarning>.unmodifiable(claimWarnings);

  final List<GraphIssue> issues;
  final List<MahramClaimWarning> claimWarnings;

  bool get isAllowed => issues.isEmpty;
}

/// Single domain gate for the closed 23-category mahram table (Plan §٤).
///
/// It evaluates every union at any tree size and for deceased persons as well.
/// Biological and breastfeeding-derived lineage are kept separate so a mere
/// lactation link never becomes a biological parent link. The gate is pure
/// Dart and deterministic under input permutation.
class MahramGate {
  const MahramGate();

  /// Checks one candidate union against the supplied graph.
  ///
  /// [unions] contains the existing recorded unions; if it already includes
  /// [candidateUnion] (same id), that entry is ignored while checking the
  /// candidate itself.
  MahramCheckResult checkCandidate({
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    List<BreastfeedingLink> breastfeedingLinks = const <BreastfeedingLink>[],
    List<RelationClaim> claims = const <RelationClaim>[],
    required UnionPeriod candidateUnion,
  }) {
    final _MahramIndex index = _MahramIndex(
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      breastfeedingLinks: breastfeedingLinks,
      claims: claims,
    );
    return _checkUnion(index, candidateUnion);
  }

  /// Returns all forbidden-union issues for every recorded union, sorted by
  /// union id then reason order.
  List<GraphIssue> audit({
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    List<BreastfeedingLink> breastfeedingLinks = const <BreastfeedingLink>[],
    List<RelationClaim> claims = const <RelationClaim>[],
  }) {
    final _MahramIndex index = _MahramIndex(
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      breastfeedingLinks: breastfeedingLinks,
      claims: claims,
    );
    final List<UnionPeriod> ordered = <UnionPeriod>[
      ...unions,
    ]..sort((UnionPeriod a, UnionPeriod b) => a.id.value.compareTo(b.id.value));
    final List<GraphIssue> issues = <GraphIssue>[];
    for (final UnionPeriod union in ordered) {
      issues.addAll(_checkUnion(index, union).issues);
    }
    return List<GraphIssue>.unmodifiable(issues);
  }

  MahramCheckResult _checkUnion(_MahramIndex index, UnionPeriod union) {
    final Person? a = index.peopleById[union.personAId];
    final Person? b = index.peopleById[union.personBId];
    final Set<UnionForbiddenReason> reasons = <UnionForbiddenReason>{};
    if (a != null && b != null && a.id != b.id) {
      if (union.state == UnionState.contracted &&
          union.consummation == ConsummationStatus.consummated) {
        reasons.add(UnionForbiddenReason.consummationStateConflict);
      }
      _temporalReasons(index, union, a, b, reasons);
      _lineageReasons(index, a, b, reasons);
      _affinityReasons(index, union, a, b, reasons);
      _combinationReasons(index, union, a, b, reasons);
    }
    final List<UnionForbiddenReason> sorted = reasons.toList()
      ..sort((x, y) => x.index.compareTo(y.index));
    final List<GraphIssue> issues = <GraphIssue>[
      for (final UnionForbiddenReason reason in sorted)
        GraphIssue(
          code: GraphIssueCode.forbiddenUnion,
          reason: reason,
          message:
              'Union "${union.id.value}" between '
              '"${union.personAId.value}" and "${union.personBId.value}" '
              'is forbidden: ${reason.name}',
          personIds: <PersonId>[union.personAId, union.personBId],
        ),
    ];
    final List<MahramClaimWarning> warnings = <MahramClaimWarning>[];
    if (a != null && b != null) {
      warnings.addAll(index.claimWarningsBetween(a.id, b.id));
    }
    return MahramCheckResult(issues: issues, claimWarnings: warnings);
  }

  void _temporalReasons(
    _MahramIndex index,
    UnionPeriod union,
    Person a,
    Person b,
    Set<UnionForbiddenReason> reasons,
  ) {
    for (final Person person in <Person>[a, b]) {
      final birth = person.birthDate;
      final death = person.deathDate;
      if (birth != null && union.start != null) {
        if (union.start!.isDefinitelyBefore(birth)) {
          reasons.add(UnionForbiddenReason.unionBeforeBirth);
        }
      }
      if (death != null && union.start != null) {
        if (union.start!.isDefinitelyAfter(death)) {
          reasons.add(UnionForbiddenReason.unionAfterDeath);
        }
      }
      if (birth != null && union.end != null) {
        if (union.end!.isDefinitelyBefore(birth)) {
          reasons.add(UnionForbiddenReason.unionEndBeforeBirth);
        }
      }
      if (death != null && union.end != null) {
        if (union.end!.isDefinitelyAfter(death)) {
          reasons.add(UnionForbiddenReason.unionEndAfterDeath);
        }
      }
    }
  }

  void _lineageReasons(
    _MahramIndex index,
    Person a,
    Person b,
    Set<UnionForbiddenReason> reasons,
  ) {
    final _LineageKind blood = index.lineageRelation(
      a.id,
      b.id,
      parents: index.parentsBiological,
      ancestors: index.ancestorsBiological,
    );
    if (blood != _LineageKind.none) {
      reasons.add(_reasonForLineage(blood));
      return;
    }
    final _LineageKind milk = index.lineageRelation(
      a.id,
      b.id,
      parents: index.parentsMahram,
      ancestors: index.ancestorsMahram,
    );
    if (milk != _LineageKind.none) {
      reasons.add(UnionForbiddenReason.breastfeedingKinship);
    }
  }

  UnionForbiddenReason _reasonForLineage(_LineageKind kind) {
    return switch (kind) {
      _LineageKind.ancestor => UnionForbiddenReason.lineageAscendant,
      _LineageKind.sibling => UnionForbiddenReason.lineageSiblings,
      _LineageKind.uncleAunt => UnionForbiddenReason.lineageUncleAunt,
      _LineageKind.nephewNiece => UnionForbiddenReason.lineageNephewNiece,
      _LineageKind.none => UnionForbiddenReason.lineageAscendant,
    };
  }

  void _affinityReasons(
    _MahramIndex index,
    UnionPeriod union,
    Person a,
    Person b,
    Set<UnionForbiddenReason> reasons,
  ) {
    void scanParty(Person party, Person other, {required bool partyIsA}) {
      for (final UnionPeriod existing in index.unionsOf(party.id)) {
        if (identical(existing, union) || existing.id == union.id) {
          continue;
        }
        final PersonId? partnerId = existing.partnerOf(party.id);
        if (partnerId == null || partnerId == other.id) {
          continue;
        }
        final Person? partner = index.peopleById[partnerId];
        if (partner == null) {
          continue;
        }
        // This party married an ancestor of the other party.
        if (index.isAncestorMahram(partnerId, other.id)) {
          if (party.sex == PersonSex.male && other.sex == PersonSex.female) {
            if (existing.isConsummatedForMahram) {
              reasons.add(UnionForbiddenReason.stepdaughter);
              reasons.add(UnionForbiddenReason.mothersHusband);
            }
          } else if (other.sex == PersonSex.male ||
              party.sex == PersonSex.female) {
            reasons.add(UnionForbiddenReason.fathersWife);
            reasons.add(UnionForbiddenReason.stepson);
          } else {
            reasons.add(UnionForbiddenReason.stepdaughter);
            reasons.add(UnionForbiddenReason.mothersHusband);
          }
        }
        // This party married a descendant of the other party. A
        // pre-consummation contract (contracted/not consummated) does not
        // retroactively forbid the ancestor spouse while the stepdaughter
        // exception allows the descendant union without consummation.
        if (index.isAncestorMahram(other.id, partnerId) &&
            !(union.state == UnionState.contracted &&
                !union.isConsummatedForMahram)) {
          reasons.add(UnionForbiddenReason.spouseAscendant);
          if (other.sex == PersonSex.male) {
            reasons.add(UnionForbiddenReason.sonsWife);
          } else if (other.sex == PersonSex.female) {
            reasons.add(UnionForbiddenReason.daughtersHusband);
          } else if (partyIsA) {
            reasons.add(UnionForbiddenReason.sonsWife);
          } else {
            reasons.add(UnionForbiddenReason.daughtersHusband);
          }
        }
      }
    }

    scanParty(a, b, partyIsA: true);
    scanParty(b, a, partyIsA: false);
  }

  void _combinationReasons(
    _MahramIndex index,
    UnionPeriod union,
    Person a,
    Person b,
    Set<UnionForbiddenReason> reasons,
  ) {
    // Combining two sisters or a woman and her aunt (including milk ties).
    void scanCombination(Person party, Person other) {
      for (final UnionPeriod existing in index.unionsOf(party.id)) {
        if (identical(existing, union) || existing.id == union.id) {
          continue;
        }
        final PersonId? partnerId = existing.partnerOf(party.id);
        if (partnerId == null || partnerId == other.id) {
          continue;
        }
        final bool sisters =
            index.lineageRelation(
              partnerId,
              other.id,
              parents: index.parentsMahram,
              ancestors: index.ancestorsMahram,
            ) ==
            _LineageKind.sibling;
        final bool aunt =
            !sisters && index.isUncleAuntRelation(partnerId, other.id);
        if (!sisters && !aunt) {
          continue;
        }
        final _Overlap overlap = index.overlap(union, existing);
        if (overlap == _Overlap.unknown) {
          reasons.add(UnionForbiddenReason.temporalUnknown);
        } else if (overlap == _Overlap.conflict) {
          reasons.add(
            sisters
                ? UnionForbiddenReason.twoSisters
                : UnionForbiddenReason.womanAndAunt,
          );
        }
      }
    }

    scanCombination(a, b);
    scanCombination(b, a);

    // Limits, iddah and unknown-state hazards for both parties.
    for (final Person party in <Person>[a, b]) {
      final PersonId otherId = party.id == a.id ? b.id : a.id;
      int activeCount = _isActive(union.state) ? 1 : 0;
      bool hasUnknownForWoman = false;
      for (final UnionPeriod existing in index.unionsOf(party.id)) {
        if (identical(existing, union) || existing.id == union.id) {
          continue;
        }
        final PersonId? partnerId = existing.partnerOf(party.id);
        if (partnerId == null || partnerId == otherId) {
          continue;
        }
        if (_isActive(existing.state)) {
          activeCount++;
        }
        if (existing.state == UnionState.unknown &&
            (party.sex == PersonSex.female || party.sex == null) &&
            _isActive(union.state)) {
          hasUnknownForWoman = true;
        }
        final bool iddahState =
            existing.state == UnionState.revocablyDivorced ||
            existing.state == UnionState.waitingPeriod;
        final bool partyCanBeInIddah =
            party.sex == PersonSex.female || party.sex == null;
        if (iddahState && partyCanBeInIddah) {
          final bool provenBefore =
              union.state == UnionState.irrevocablyDivorced ||
                  union.state == UnionState.widowed
              ? union.end != null &&
                    existing.start != null &&
                    union.end!.isDefinitelyBefore(existing.start!)
              : false;
          if (!provenBefore) {
            reasons.add(UnionForbiddenReason.iddah);
          }
        }
      }
      if (hasUnknownForWoman) {
        reasons.add(UnionForbiddenReason.temporalUnknown);
      }
      if (party.sex == PersonSex.female) {
        if (activeCount > 1) {
          reasons.add(UnionForbiddenReason.womanSecondUnion);
        }
      } else if (activeCount > 4) {
        reasons.add(UnionForbiddenReason.fifthWife);
      }
    }
  }
}

enum _LineageKind { none, ancestor, sibling, uncleAunt, nephewNiece }

enum _Overlap { none, conflict, unknown }

bool _isActive(UnionState state) =>
    state == UnionState.contracted ||
    state == UnionState.current ||
    state == UnionState.revocablyDivorced;

class _MahramIndex {
  _MahramIndex({
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    required List<BreastfeedingLink> breastfeedingLinks,
    required List<RelationClaim> claims,
  }) : peopleById = <PersonId, Person>{
         for (final Person person in people) person.id: person,
       },
       claims = List<RelationClaim>.unmodifiable(
         <RelationClaim>[...claims]..sort(
           (RelationClaim a, RelationClaim b) =>
               a.id.value.compareTo(b.id.value),
         ),
       ) {
    for (final Person person in people) {
      parentsBiological[person.id] = <PersonId>{};
      parentsMahram[person.id] = <PersonId>{};
      _unionsByPerson[person.id] = <UnionPeriod>[];
    }
    for (final ParentLink link in parentLinks) {
      if (link.type != ParentLinkType.biological ||
          link.status != ParentLinkStatus.confirmed) {
        continue;
      }
      parentsBiological
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
      parentsMahram
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
    }
    // Milk parents: wet nurse and resolved milk father are added to the
    // mahram-only lineage graph, never to biological parent maps.
    for (final BreastfeedingLink link in breastfeedingLinks) {
      if (link.childId == link.wetNurseId) {
        continue;
      }
      parentsMahram
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.wetNurseId);
      final PersonId? father = _resolveMilkFather(link, unions);
      if (father != null &&
          father != link.childId &&
          father != link.wetNurseId) {
        parentsMahram.putIfAbsent(link.childId, () => <PersonId>{}).add(father);
      }
    }
    for (final UnionPeriod union in unions) {
      _unionsByPerson
          .putIfAbsent(union.personAId, () => <UnionPeriod>[])
          .add(union);
      if (union.personBId != union.personAId) {
        _unionsByPerson
            .putIfAbsent(union.personBId, () => <UnionPeriod>[])
            .add(union);
      }
    }
  }

  final Map<PersonId, Person> peopleById;
  final List<RelationClaim> claims;
  final Map<PersonId, Set<PersonId>> parentsBiological =
      <PersonId, Set<PersonId>>{};
  final Map<PersonId, Set<PersonId>> parentsMahram =
      <PersonId, Set<PersonId>>{};
  final Map<PersonId, List<UnionPeriod>> _unionsByPerson =
      <PersonId, List<UnionPeriod>>{};
  final Map<PersonId, Set<PersonId>> _ancestorsBiological =
      <PersonId, Set<PersonId>>{};
  final Map<PersonId, Set<PersonId>> _ancestorsMahram =
      <PersonId, Set<PersonId>>{};

  List<UnionPeriod> unionsOf(PersonId id) =>
      _unionsByPerson[id] ?? const <UnionPeriod>[];

  PersonId? _resolveMilkFather(
    BreastfeedingLink link,
    List<UnionPeriod> unions,
  ) {
    if (link.wetNurseHusbandId != null) {
      return link.wetNurseHusbandId;
    }
    final Set<PersonId> candidates = <PersonId>{};
    for (final UnionPeriod union in unions) {
      if (!union.involves(link.wetNurseId)) {
        continue;
      }
      final PersonId? partner = union.partnerOf(link.wetNurseId);
      if (partner == null || partner == link.childId) {
        continue;
      }
      final Person? person = peopleById[partner];
      if (person != null && person.sex == PersonSex.male) {
        candidates.add(partner);
      }
    }
    return candidates.length == 1 ? candidates.single : null;
  }

  Set<PersonId> _ancestors(
    PersonId personId,
    Map<PersonId, Set<PersonId>> parents,
    Map<PersonId, Set<PersonId>> cache,
  ) {
    final Set<PersonId>? cached = cache[personId];
    if (cached != null) {
      return cached;
    }
    final Set<PersonId> result = <PersonId>{};
    final List<PersonId> queue = <PersonId>[...?parents[personId]];
    while (queue.isNotEmpty) {
      final PersonId current = queue.removeLast();
      if (current == personId || !result.add(current)) {
        continue;
      }
      queue.addAll(parents[current] ?? const <PersonId>{});
    }
    cache[personId] = result;
    return result;
  }

  Map<PersonId, Set<PersonId>> get ancestorsBiological => _ancestorsBiological;
  Map<PersonId, Set<PersonId>> get ancestorsMahram => _ancestorsMahram;

  bool _isAncestorIn(
    PersonId ancestor,
    PersonId descendant,
    Map<PersonId, Set<PersonId>> parents,
    Map<PersonId, Set<PersonId>> cache,
  ) {
    if (ancestor == descendant) {
      return false;
    }
    return _ancestors(descendant, parents, cache).contains(ancestor);
  }

  bool isAncestorMahram(PersonId ancestor, PersonId descendant) =>
      _isAncestorIn(ancestor, descendant, parentsMahram, _ancestorsMahram);

  bool _shareParent(
    PersonId a,
    PersonId b,
    Map<PersonId, Set<PersonId>> parents,
  ) {
    if (a == b) {
      return false;
    }
    final Set<PersonId> pa = parents[a] ?? const <PersonId>{};
    final Set<PersonId> pb = parents[b] ?? const <PersonId>{};
    if (pa.isEmpty || pb.isEmpty) {
      return false;
    }
    for (final PersonId parent in pa) {
      if (pb.contains(parent)) {
        return true;
      }
    }
    return false;
  }

  _LineageKind lineageRelation(
    PersonId a,
    PersonId b, {
    required Map<PersonId, Set<PersonId>> parents,
    required Map<PersonId, Set<PersonId>> ancestors,
  }) {
    if (a == b) {
      return _LineageKind.none;
    }
    if (_isAncestorIn(a, b, parents, ancestors) ||
        _isAncestorIn(b, a, parents, ancestors)) {
      return _LineageKind.ancestor;
    }
    if (_shareParent(a, b, parents)) {
      return _LineageKind.sibling;
    }
    final Set<PersonId> ancestorsOfA = _ancestors(a, parents, ancestors);
    for (final PersonId ancestor in ancestorsOfA) {
      if (_shareParent(b, ancestor, parents)) {
        return _LineageKind.uncleAunt;
      }
    }
    final Set<PersonId> ancestorsOfB = _ancestors(b, parents, ancestors);
    for (final PersonId ancestor in ancestorsOfB) {
      if (_shareParent(a, ancestor, parents)) {
        return _LineageKind.nephewNiece;
      }
    }
    return _LineageKind.none;
  }

  bool isUncleAuntRelation(PersonId a, PersonId b) {
    if (a == b) {
      return false;
    }
    for (final PersonId ancestor in _ancestors(
      a,
      parentsMahram,
      _ancestorsMahram,
    )) {
      if (_shareParent(b, ancestor, parentsMahram)) {
        return true;
      }
    }
    for (final PersonId ancestor in _ancestors(
      b,
      parentsMahram,
      _ancestorsMahram,
    )) {
      if (_shareParent(a, ancestor, parentsMahram)) {
        return true;
      }
    }
    return false;
  }

  _Overlap overlap(UnionPeriod first, UnionPeriod second) {
    final bool firstActive = _isActive(first.state);
    final bool secondActive = _isActive(second.state);
    final bool firstIddah =
        first.state == UnionState.revocablyDivorced ||
        first.state == UnionState.waitingPeriod;
    final bool secondIddah =
        second.state == UnionState.revocablyDivorced ||
        second.state == UnionState.waitingPeriod;
    if (firstActive && secondActive) {
      return _Overlap.conflict;
    }
    if ((firstIddah && (secondActive || secondIddah)) ||
        (secondIddah && (firstActive || secondIddah))) {
      return _Overlap.conflict;
    }
    if (first.state == UnionState.unknown ||
        second.state == UnionState.unknown) {
      return _Overlap.unknown;
    }
    if (_datesProveSeparation(first, second)) {
      return _Overlap.none;
    }
    return _Overlap.unknown;
  }

  bool _datesProveSeparation(UnionPeriod first, UnionPeriod second) {
    if (first.end != null &&
        second.start != null &&
        first.end!.isDefinitelyBefore(second.start!)) {
      return true;
    }
    if (second.end != null &&
        first.start != null &&
        second.end!.isDefinitelyBefore(first.start!)) {
      return true;
    }
    return false;
  }

  List<MahramClaimWarning> claimWarningsBetween(PersonId a, PersonId b) {
    final List<MahramClaimWarning> warnings = <MahramClaimWarning>[];
    for (final RelationClaim claim in claims) {
      if (claim.status == ClaimStatus.verified) {
        continue;
      }
      final bool direct =
          (claim.subjectId == a && claim.relativeId == b) ||
          (claim.subjectId == b && claim.relativeId == a);
      if (!direct) {
        continue;
      }
      warnings.add(
        MahramClaimWarning(
          claimId: claim.id,
          subjectId: claim.subjectId,
          relativeId: claim.relativeId,
        ),
      );
    }
    warnings.sort(
      (MahramClaimWarning x, MahramClaimWarning y) =>
          x.claimId.value.compareTo(y.claimId.value),
    );
    return warnings;
  }
}
