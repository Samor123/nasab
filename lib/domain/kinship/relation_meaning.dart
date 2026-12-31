import '../family/claim.dart';
import 'relation_code.dart';
import 'relation_evidence.dart';

/// One derived meaning for a center/target pair with its supporting evidence.
///
/// A proven meaning always carries at least one evidence and can never use
/// [RelationCode.undetermined] or [RelationCode.searchIncomplete]. Only
/// [RelationMeaning.undetermined] and [RelationMeaning.searchIncomplete] have
/// no evidence. [evidences] keeps every distinct proof merged for the same
/// meaning in deterministic primary-first order; [evidence] is the first
/// (primary) proof. [claims] keeps the user declarations that corroborate a
/// proven meaning (or, for a declaration-only meaning, the claim carried by
/// [ClaimEvidence]) sorted by identifier, so sources survive merging without
/// repeating the meaning. Several distinct meanings may belong to one pair;
/// each meaning keeps its own evidence and explanation chain.
class RelationMeaning {
  const RelationMeaning._({
    required this.code,
    required this.evidences,
    required this.claims,
    required this.supportingClaimIds,
  });

  /// Creates a proven meaning whose primary proof is [evidence].
  ///
  /// [additionalEvidences] lists alternative independent proofs already in
  /// deterministic order. Exact duplicate evidences are collapsed.
  factory RelationMeaning.proven({
    required RelationCode code,
    required RelationEvidence evidence,
    Iterable<RelationEvidence> additionalEvidences = const <RelationEvidence>[],
    Iterable<RelationClaim> claims = const <RelationClaim>[],
    Iterable<ClaimId> supportingClaimIds = const <ClaimId>[],
  }) {
    _checkProvenCode(code);
    if (code == RelationCode.composedPath &&
        evidence is! ComposedPathEvidence) {
      throw ArgumentError.value(
        evidence,
        'evidence',
        'composed_path requires ComposedPathEvidence',
      );
    }
    final List<RelationEvidence> all = _uniqueEvidences(<RelationEvidence>[
      evidence,
      ...additionalEvidences,
    ]);
    if (code == RelationCode.composedPath &&
        all.any((RelationEvidence item) => item is! ComposedPathEvidence)) {
      throw ArgumentError.value(
        evidence,
        'evidence',
        'composed_path requires ComposedPathEvidence proofs',
      );
    }
    return RelationMeaning._(
      code: code,
      evidences: List<RelationEvidence>.unmodifiable(all),
      claims: _sortedClaims(claims),
      supportingClaimIds: _sortedClaimIds(supportingClaimIds),
    );
  }

  /// Creates a proven meaning from a non-empty ordered evidence list.
  ///
  /// The caller supplies the canonical deterministic order (for example
  /// [compareRelationEvidence]). Duplicate evidences are collapsed while
  /// keeping the first occurrence, and the first item becomes [evidence].
  factory RelationMeaning.merged({
    required RelationCode code,
    required Iterable<RelationEvidence> evidences,
    Iterable<RelationClaim> claims = const <RelationClaim>[],
    Iterable<ClaimId> supportingClaimIds = const <ClaimId>[],
  }) {
    _checkProvenCode(code);
    final List<RelationEvidence> all = _uniqueEvidences(evidences);
    if (all.isEmpty) {
      throw ArgumentError.value(
        evidences,
        'evidences',
        'a proven meaning needs at least one evidence',
      );
    }
    if (code == RelationCode.composedPath &&
        all.any((RelationEvidence item) => item is! ComposedPathEvidence)) {
      throw ArgumentError.value(
        evidences,
        'evidences',
        'composed_path requires ComposedPathEvidence proofs',
      );
    }
    return RelationMeaning._(
      code: code,
      evidences: List<RelationEvidence>.unmodifiable(all),
      claims: _sortedClaims(claims),
      supportingClaimIds: _sortedClaimIds(supportingClaimIds),
    );
  }

  /// Creates the explicit no-relation meaning.
  const RelationMeaning.undetermined()
    : code = RelationCode.undetermined,
      evidences = const <RelationEvidence>[],
      claims = const <RelationClaim>[],
      supportingClaimIds = const <ClaimId>[];

  /// Creates the explicit incomplete-search meaning.
  const RelationMeaning.searchIncomplete()
    : code = RelationCode.searchIncomplete,
      evidences = const <RelationEvidence>[],
      claims = const <RelationClaim>[],
      supportingClaimIds = const <ClaimId>[];

  final RelationCode code;

  /// Every distinct proof merged into this meaning; empty when unproven.
  final List<RelationEvidence> evidences;

  /// Relation claims attached to this meaning as retained sources.
  final List<RelationClaim> claims;

  /// Sorted unique declarations (direct or third-party) that proved a refined
  /// sibling type. Unlike [claims], these are provenance identifiers only and
  /// do not add a relation or a claim evidence.
  final List<ClaimId> supportingClaimIds;

  /// Primary proof (first in [evidences]), or `null` when unproven.
  RelationEvidence? get evidence => evidences.isEmpty ? null : evidences.first;

  /// Whether this meaning is backed by at least one proof.
  bool get isProven => evidences.isNotEmpty;

  /// Number of independent proofs merged into this meaning.
  int get evidenceCount => evidences.length;

  bool get hasClaimSources => claims.isNotEmpty;

  bool get hasSupportingClaimIds => supportingClaimIds.isNotEmpty;

  /// Returns a copy that also retains [claim] as a source.
  RelationMeaning withClaim(RelationClaim claim) {
    if (!isProven) {
      throw StateError('Cannot attach a claim to ${code.code}');
    }
    return RelationMeaning.merged(
      code: code,
      evidences: evidences,
      claims: <RelationClaim>[...claims, claim],
      supportingClaimIds: supportingClaimIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RelationMeaning &&
      other.code == code &&
      _listEquals(other.evidences, evidences) &&
      _listEquals(other.claims, claims) &&
      _listEquals(other.supportingClaimIds, supportingClaimIds);

  @override
  int get hashCode => Object.hash(
    code,
    Object.hashAll(evidences),
    Object.hashAll(claims),
    Object.hashAll(supportingClaimIds),
  );

  @override
  String toString() => 'RelationMeaning(${code.code}, $evidences)';
}

void _checkProvenCode(RelationCode code) {
  if (code == RelationCode.undetermined ||
      code == RelationCode.searchIncomplete) {
    throw ArgumentError.value(
      code,
      'code',
      '${code.code} is not a proven meaning; use its named constructor',
    );
  }
}

List<RelationEvidence> _uniqueEvidences(Iterable<RelationEvidence> evidences) {
  final List<RelationEvidence> unique = <RelationEvidence>[];
  final Set<RelationEvidence> seen = <RelationEvidence>{};
  for (final RelationEvidence evidence in evidences) {
    if (seen.add(evidence)) {
      unique.add(evidence);
    }
  }
  return unique;
}

List<RelationClaim> _sortedClaims(Iterable<RelationClaim> claims) {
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

List<ClaimId> _sortedClaimIds(Iterable<ClaimId> claimIds) {
  final List<ClaimId> sorted = claimIds.toSet().toList()
    ..sort(
      (ClaimId first, ClaimId second) => first.value.compareTo(second.value),
    );
  return List<ClaimId>.unmodifiable(sorted);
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
