import '../../family/claim.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Merges candidate meanings that share a [RelationCode] into one meaning.
///
/// Distinct proofs of the same relation collapse into
/// [RelationMeaning.evidences] sorted canonically by [compareRelationEvidence],
/// so shared parents, shared grandparents or alternative marriage proofs never
/// repeat a meaning or inflate a relation count. Claim declarations merge into
/// [RelationMeaning.claims] sorted by claim identifier. A declaration-only
/// [ClaimEvidence] stays as the proof only while no confirmed evidence exists
/// for that code; once confirmed evidence exists it remains a source claim
/// without repeating the label. The merge is independent of input order.
class EvidenceMerger {
  const EvidenceMerger();

  /// Returns one proven meaning per distinct code plus any unproven special
  /// meanings ([RelationMeaning.undetermined] or
  /// [RelationMeaning.searchIncomplete]), ordered by [RelationCode]
  /// declaration order.
  List<RelationMeaning> merge(Iterable<RelationMeaning> candidates) {
    final Map<RelationCode, _MeaningAccumulator> provenByCode =
        <RelationCode, _MeaningAccumulator>{};
    final Set<RelationCode> unprovenCodes = <RelationCode>{};
    for (final RelationMeaning meaning in candidates) {
      if (!meaning.isProven) {
        unprovenCodes.add(meaning.code);
        continue;
      }
      provenByCode
          .putIfAbsent(meaning.code, () => _MeaningAccumulator())
          .add(meaning);
    }

    final List<RelationMeaning> merged = <RelationMeaning>[
      for (final MapEntry<RelationCode, _MeaningAccumulator> entry
          in provenByCode.entries)
        entry.value.build(entry.key),
    ];
    for (final RelationCode code in unprovenCodes) {
      if (provenByCode.containsKey(code)) {
        continue;
      }
      merged.add(
        code == RelationCode.searchIncomplete
            ? const RelationMeaning.searchIncomplete()
            : const RelationMeaning.undetermined(),
      );
    }
    merged.sort(
      (RelationMeaning first, RelationMeaning second) =>
          first.code.index.compareTo(second.code.index),
    );
    return List<RelationMeaning>.unmodifiable(merged);
  }

  /// Sorts and deduplicates [evidences] by [compareRelationEvidence].
  static List<RelationEvidence> sortedUniqueEvidences(
    Iterable<RelationEvidence> evidences,
  ) {
    final List<RelationEvidence> unique = <RelationEvidence>[
      ...<RelationEvidence>{...evidences},
    ]..sort(compareRelationEvidence);
    return List<RelationEvidence>.unmodifiable(unique);
  }
}

class _MeaningAccumulator {
  final List<RelationEvidence> _confirmed = <RelationEvidence>[];
  final List<RelationEvidence> _claimOnly = <RelationEvidence>[];
  final List<RelationClaim> _claims = <RelationClaim>[];
  final List<ClaimId> _supportingClaimIds = <ClaimId>[];

  void add(RelationMeaning meaning) {
    _claims.addAll(meaning.claims);
    _supportingClaimIds.addAll(meaning.supportingClaimIds);
    for (final RelationEvidence evidence in meaning.evidences) {
      if (evidence is ClaimEvidence) {
        _claims.add(evidence.claim);
        _claimOnly.add(evidence);
      } else {
        _confirmed.add(evidence);
      }
    }
  }

  RelationMeaning build(RelationCode code) {
    final List<RelationEvidence> chosen = _confirmed.isNotEmpty
        ? _confirmed
        : _claimOnly;
    return RelationMeaning.merged(
      code: code,
      evidences: EvidenceMerger.sortedUniqueEvidences(chosen),
      claims: _sortedUniqueClaims(_claims),
      supportingClaimIds: _sortedUniqueClaimIds(_supportingClaimIds),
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

List<ClaimId> _sortedUniqueClaimIds(Iterable<ClaimId> claimIds) {
  final List<ClaimId> sorted = claimIds.toSet().toList()
    ..sort(
      (ClaimId first, ClaimId second) => first.value.compareTo(second.value),
    );
  return List<ClaimId>.unmodifiable(sorted);
}
