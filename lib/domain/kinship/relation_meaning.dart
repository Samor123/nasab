import '../family/claim.dart';
import 'relation_code.dart';
import 'relation_evidence.dart';

/// One derived meaning for a center/target pair with its supporting evidence.
///
/// A proven meaning always carries evidence and can never use
/// [RelationCode.undetermined] or [RelationCode.searchIncomplete]. Only
/// [RelationMeaning.undetermined] and [RelationMeaning.searchIncomplete] have
/// no evidence. [claims] keeps the user declarations that corroborate a
/// proven meaning (or, for a declaration-only meaning, the claim carried by
/// [ClaimEvidence]) sorted by identifier, so sources survive merging without
/// repeating the meaning. Later resolution stages may attach several distinct
/// meanings to one pair; each meaning keeps its own evidence.
class RelationMeaning {
  const RelationMeaning._({
    required this.code,
    required this.evidence,
    required this.claims,
  });

  /// Creates a proven meaning with the records that prove it.
  factory RelationMeaning.proven({
    required RelationCode code,
    required RelationEvidence evidence,
    Iterable<RelationClaim> claims = const <RelationClaim>[],
  }) {
    if (code == RelationCode.undetermined ||
        code == RelationCode.searchIncomplete) {
      throw ArgumentError.value(
        code,
        'code',
        '${code.code} is not a proven meaning; use its named constructor',
      );
    }
    return RelationMeaning._(
      code: code,
      evidence: evidence,
      claims: _sortedClaims(claims),
    );
  }

  /// Creates the explicit no-relation meaning.
  const RelationMeaning.undetermined()
    : code = RelationCode.undetermined,
      evidence = null,
      claims = const <RelationClaim>[];

  /// Creates the explicit incomplete-search meaning.
  const RelationMeaning.searchIncomplete()
    : code = RelationCode.searchIncomplete,
      evidence = null,
      claims = const <RelationClaim>[];

  final RelationCode code;
  final RelationEvidence? evidence;

  /// Relation claims attached to this meaning as retained sources.
  final List<RelationClaim> claims;

  bool get hasClaimSources => claims.isNotEmpty;

  /// Returns a copy that also retains [claim] as a source.
  RelationMeaning withClaim(RelationClaim claim) {
    final RelationEvidence? currentEvidence = evidence;
    if (currentEvidence == null) {
      throw StateError('Cannot attach a claim to ${code.code}');
    }
    return RelationMeaning.proven(
      code: code,
      evidence: currentEvidence,
      claims: <RelationClaim>[...claims, claim],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RelationMeaning &&
      other.code == code &&
      other.evidence == evidence &&
      _listEquals(other.claims, claims);

  @override
  int get hashCode => Object.hash(code, evidence, Object.hashAll(claims));

  @override
  String toString() => 'RelationMeaning(${code.code}, $evidence)';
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
