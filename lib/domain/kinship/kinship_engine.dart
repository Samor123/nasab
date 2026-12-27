import '../family/claim.dart';
import '../family/family_tree.dart';
import '../family/person.dart';
import 'relation_code.dart';
import 'relation_evidence.dart';
import 'relation_meaning.dart';
import 'rules/affinity_rules.dart';
import 'rules/claim_rules.dart';
import 'rules/lineage_path_rules.dart';
import 'rules/lineage_rules.dart';
import 'rules/sibling_rules.dart';
import 'search_limits.dart';

/// Result of resolving kinship meanings for one center/target pair.
///
/// [meanings] is immutable and always non-empty. It contains one distinct
/// proven meaning per relation code found for the pair, ordered by
/// [RelationCode] declaration order, or a single [RelationCode.undetermined]
/// meaning with no evidence when no relation follows from the recorded links.
/// When the bounded search hits its limits [isComplete] is `false`; if no
/// meaning was proven in that incomplete search the single meaning is
/// [RelationCode.searchIncomplete] instead of `undetermined`, so an unfinished
/// search never asserts absence of kinship. [pendingClaims] lists claim
/// declarations between the same two persons that contradict recorded facts
/// and therefore stay under review without producing a meaning. Later
/// resolution stages attach ranking, merging and counting without changing
/// this contract.
class KinshipResolution {
  KinshipResolution({
    required this.centerId,
    required this.targetId,
    required Iterable<RelationMeaning> meanings,
    this.isComplete = true,
    Iterable<RelationClaim> pendingClaims = const <RelationClaim>[],
  }) : meanings = List<RelationMeaning>.unmodifiable(meanings),
       pendingClaims = _sortedUniqueClaims(pendingClaims) {
    if (this.meanings.isEmpty) {
      throw ArgumentError.value(
        meanings,
        'meanings',
        'a kinship resolution needs at least one meaning',
      );
    }
  }

  final PersonId centerId;
  final PersonId targetId;
  final List<RelationMeaning> meanings;

  /// Whether the bounded search finished within its configured limits.
  final bool isComplete;

  /// Contradicting relation claims kept under review, sorted by claim id.
  final List<RelationClaim> pendingClaims;

  /// First meaning in deterministic order; never throws for a valid result.
  RelationMeaning get primary => meanings.first;

  RelationCode get primaryCode => primary.code;

  bool get isSearchIncomplete => !isComplete;

  bool get hasPendingClaims => pendingClaims.isNotEmpty;

  bool get isUndetermined =>
      isComplete &&
      meanings.length == 1 &&
      primary.code == RelationCode.undetermined;

  @override
  bool operator ==(Object other) =>
      other is KinshipResolution &&
      other.centerId == centerId &&
      other.targetId == targetId &&
      other.isComplete == isComplete &&
      _listEquals(other.meanings, meanings) &&
      _listEquals(other.pendingClaims, pendingClaims);

  @override
  int get hashCode => Object.hash(
    centerId,
    targetId,
    isComplete,
    Object.hashAll(meanings),
    Object.hashAll(pendingClaims),
  );

  @override
  String toString() =>
      'KinshipResolution(${centerId.value} -> ${targetId.value}: '
      '${meanings.map((RelationMeaning meaning) => meaning.code.code).join(', ')}'
      '${isComplete ? '' : ', incomplete'})';
}

/// Computes kinship meanings inside one [FamilyTree].
///
/// The engine is pure Dart and holds no UI, persistence or formatting state.
/// It resolves only identifiers from its own tree; the same identifier in
/// another tree is a different person. Both sides of a pair are evaluated in
/// the same tree, and an unknown identifier is rejected instead of being
/// guessed. Input order of people, links, unions and claims never affects the
/// result.
///
/// Confirmed biological lineage resolves direct parents and children,
/// siblings, grandparents and further ancestors, grandchildren and further
/// descendants, siblings' descendants, paternal and maternal uncles and
/// aunts, cousins and further blood branches across generations, each with
/// role evidence. Explicit union records resolve current spouses and in-laws
/// and time-aware compound affinity (co-brothers-in-law, co-sisters-in-law
/// and co-wives) with their own evidence. Relation claims contribute their
/// declared meaning only while consistent with recorded facts, merge into the
/// confirmed meaning when supported and never derive extra branches; claims
/// under review are returned in [KinshipResolution.pendingClaims] and expose
/// no relation. Cross-generation search obeys [searchLimits] and reports
/// incompleteness instead of proving absence. Ranking and counting belong to
/// later plan items.
class KinshipEngine {
  KinshipEngine(this.tree, {this.searchLimits = const KinshipSearchLimits()});

  final FamilyTree tree;
  final KinshipSearchLimits searchLimits;

  static const LineageRules _lineageRules = LineageRules();
  static const SiblingRules _siblingRules = SiblingRules();
  static const LineagePathRules _pathRules = LineagePathRules();
  static const AffinityRules _affinityRules = AffinityRules();

  /// Resolves the relation of [targetId] as seen from [centerId].
  ///
  /// Throws [ArgumentError] when either identifier is not a person in [tree].
  KinshipResolution resolve({
    required PersonId centerId,
    required PersonId targetId,
  }) {
    _requirePerson(centerId, 'centerId');
    _requirePerson(targetId, 'targetId');

    if (centerId == targetId) {
      return _undetermined(centerId, targetId);
    }

    final Map<RelationCode, RelationMeaning> meaningsByCode =
        <RelationCode, RelationMeaning>{};
    void collect(RelationMeaning? meaning) {
      if (meaning != null) {
        meaningsByCode.putIfAbsent(meaning.code, () => meaning);
      }
    }

    collect(
      _lineageRules.evaluate(
        tree: tree,
        centerId: centerId,
        targetId: targetId,
      ),
    );
    collect(
      _siblingRules.evaluate(
        tree: tree,
        centerId: centerId,
        targetId: targetId,
      ),
    );
    final LineagePathEvaluation pathEvaluation = _pathRules.evaluateWithLimits(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
      limits: searchLimits,
    );
    for (final RelationMeaning meaning in pathEvaluation.meanings) {
      meaningsByCode.putIfAbsent(meaning.code, () => meaning);
    }
    for (final RelationMeaning meaning in _affinityRules.evaluateAll(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
    )) {
      meaningsByCode.putIfAbsent(meaning.code, () => meaning);
    }

    final List<RelationClaim> relevantClaims =
        tree.claimsBetween(centerId, targetId).toList()..sort(
          (RelationClaim first, RelationClaim second) =>
              first.id.value.compareTo(second.id.value),
        );
    final List<RelationClaim> pendingClaims = <RelationClaim>[];
    for (final RelationClaim claim in relevantClaims) {
      if (claim.status == ClaimStatus.underReview) {
        pendingClaims.add(claim);
        continue;
      }
      final RelationCode claimedCode = ClaimRules.codeFor(claim.relation);
      final RelationCode? supportingCode = ClaimRules.supportingCodeFor(
        claim,
        meaningsByCode.keys,
      );
      if (supportingCode != null) {
        final RelationMeaning? supporting = meaningsByCode[supportingCode];
        if (supporting != null) {
          meaningsByCode[supportingCode] = supporting.withClaim(claim);
          continue;
        }
      }
      final RelationMeaning? existing = meaningsByCode[claimedCode];
      if (existing != null) {
        meaningsByCode[claimedCode] = existing.withClaim(claim);
      } else {
        meaningsByCode[claimedCode] = RelationMeaning.proven(
          code: claimedCode,
          evidence: ClaimEvidence(claim: claim),
          claims: <RelationClaim>[claim],
        );
      }
    }

    if (meaningsByCode.isEmpty) {
      if (!pathEvaluation.isComplete) {
        return KinshipResolution(
          centerId: centerId,
          targetId: targetId,
          meanings: const <RelationMeaning>[RelationMeaning.searchIncomplete()],
          isComplete: false,
          pendingClaims: pendingClaims,
        );
      }
      return _undetermined(centerId, targetId, pendingClaims: pendingClaims);
    }
    final List<RelationMeaning> ordered = meaningsByCode.values.toList()
      ..sort(
        (RelationMeaning first, RelationMeaning second) =>
            first.code.index.compareTo(second.code.index),
      );
    return KinshipResolution(
      centerId: centerId,
      targetId: targetId,
      meanings: ordered,
      isComplete: pathEvaluation.isComplete,
      pendingClaims: pendingClaims,
    );
  }

  void _requirePerson(PersonId personId, String argumentName) {
    if (!tree.hasPerson(personId)) {
      throw ArgumentError.value(
        personId.value,
        argumentName,
        'person is not in tree "${tree.id.value}"',
      );
    }
  }

  KinshipResolution _undetermined(
    PersonId centerId,
    PersonId targetId, {
    List<RelationClaim> pendingClaims = const <RelationClaim>[],
  }) {
    return KinshipResolution(
      centerId: centerId,
      targetId: targetId,
      meanings: const <RelationMeaning>[RelationMeaning.undetermined()],
      pendingClaims: pendingClaims,
    );
  }
}

List<RelationClaim> _sortedUniqueClaims(Iterable<RelationClaim> claims) {
  final Map<ClaimId, RelationClaim> byId = <ClaimId, RelationClaim>{};
  for (final RelationClaim claim in claims) {
    byId.putIfAbsent(claim.id, () => claim);
  }
  final List<RelationClaim> sorted = byId.values.toList()
    ..sort(
      (RelationClaim first, RelationClaim second) =>
          first.id.value.compareTo(second.id.value),
    );
  return List<RelationClaim>.unmodifiable(sorted);
}

bool _listEquals<T>(List<T> first, List<T> second) {
  if (first.length != second.length) {
    return false;
  }
  for (int index = 0; index < first.length; index++) {
    if (first[index] != second[index]) {
      return false;
    }
  }
  return true;
}
