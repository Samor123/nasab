import '../family/claim.dart';
import '../family/family_tree.dart';
import '../family/person.dart';
import 'relation_code.dart';
import 'relation_evidence.dart';
import 'relation_meaning.dart';
import 'resolution/evidence_merger.dart';
import 'resolution/relation_explainer.dart';
import 'resolution/relation_ranker.dart';
import 'rules/affinity_rules.dart';
import 'rules/claim_lineage_path_rules.dart';
import 'rules/claim_rules.dart';
import 'rules/composed_path_rules.dart';
import 'rules/foster_rules.dart';
import 'rules/lineage_path_rules.dart';
import 'rules/lineage_rules.dart';
import 'rules/sibling_constraint_index.dart';
import 'rules/sibling_rules.dart';
import 'search_limits.dart';

/// Result of resolving kinship meanings for one center/target pair.
///
/// [meanings] is immutable and always non-empty. It contains one distinct
/// proven meaning per relation code found for the pair, merged and ranked by
/// [RelationRanker] (current direct links, closest lineage, current affinity,
/// current compound affinity, historical affinity, declaration-only claims),
/// or a single [RelationCode.undetermined] meaning with no evidence when no
/// relation follows from the recorded links. Each meaning keeps every merged
/// proof in [RelationMeaning.evidences] and its retained claim sources in
/// [RelationMeaning.claims]; [explanations] exposes one independent structured
/// path per proof. When the bounded search hits its limits [isComplete] is
/// `false`; if no meaning was proven in that incomplete search the single
/// meaning is [RelationCode.searchIncomplete] instead of `undetermined`, so an
/// unfinished search never asserts absence of kinship. [pendingClaims] lists
/// claim declarations between the same two persons that contradict recorded
/// facts and therefore stay under review without producing a meaning.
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

  /// Independent structured explanations, one per evidence of every proven
  /// meaning in [meanings] order. Undetermined and incomplete-only results
  /// have no explanations.
  late final List<RelationExplanation> explanations =
      List<RelationExplanation>.unmodifiable(<RelationExplanation>[
        for (final RelationMeaning meaning in meanings)
          ...const RelationExplainer().explain(
            meaning: meaning,
            centerId: centerId,
            targetId: targetId,
          ),
      ]);

  /// First meaning in deterministic ranked order; never throws for a valid
  /// result.
  RelationMeaning get primary => meanings.first;

  RelationCode get primaryCode => primary.code;

  bool get isSearchIncomplete => !isComplete;

  bool get hasPendingClaims => pendingClaims.isNotEmpty;

  bool get isUndetermined =>
      isComplete &&
      meanings.length == 1 &&
      primary.code == RelationCode.undetermined;

  /// Number of distinct proven relations between the pair. A single
  /// [RelationCode.undetermined] or [RelationCode.searchIncomplete] meaning
  /// counts zero.
  int get provenRelationCount =>
      meanings.where((RelationMeaning meaning) => meaning.isProven).length;

  /// Exact number of additional relations beyond [primary], used for the
  /// "+N" indicator (two relations give `1`, three give `2`). `null` when
  /// [isComplete] is `false`, because an unfinished search must never show an
  /// unverified number.
  int? get additionalRelationCount {
    if (!isComplete) {
      return null;
    }
    final int proven = provenRelationCount;
    return proven > 1 ? proven - 1 : 0;
  }

  /// Whether to indicate more relations than the primary label: `true` when a
  /// complete result carries several proven meanings, or whenever the search
  /// is incomplete and further relations cannot be ruled out. The UI shows an
  /// exact counter from [additionalRelationCount] only when it is not `null`,
  /// and an "other relations" indicator otherwise.
  bool get hasAdditionalRelations => !isComplete || provenRelationCount > 1;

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
/// incompleteness instead of proving absence. Candidate meanings are merged by
/// [EvidenceMerger] (one meaning per code, every distinct proof kept, claims
/// retained as sources), ranked by [RelationRanker], and exposed with
/// independent explanation chains per proof; [KinshipResolution] reports the
/// verified extra-relation counter or marks an incomplete count.
class KinshipEngine {
  KinshipEngine(this.tree, {this.searchLimits = const KinshipSearchLimits()});

  final FamilyTree tree;
  final KinshipSearchLimits searchLimits;

  /// Confirmed-lineage index built once per engine instance and reused for
  /// every pair resolved by a batch perspective computation.
  late final LineagePathIndex _pathIndex = LineagePathIndex(tree);

  static const LineageRules _lineageRules = LineageRules();
  static const SiblingRules _siblingRules = SiblingRules();
  static const LineagePathRules _pathRules = LineagePathRules();
  static const AffinityRules _affinityRules = AffinityRules();
  static const FosterRules _fosterRules = FosterRules();
  static const ComposedPathRules _composedRules = ComposedPathRules();
  static const ClaimLineagePathRules _claimPathRules = ClaimLineagePathRules();

  ComposedPathSearch? _composedSearch;
  PersonId? _composedSearchCenterId;
  int _composedSearchBuildCount = 0;

  /// Number of F7 center BFS searches built by this engine instance.
  ///
  /// At most one search result is kept per center; this counter lets structural
  /// tests prove that resolving many targets from one center reuses one BFS.
  int get composedSearchBuildCount => _composedSearchBuildCount;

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

    if (tree.hasMahramIssues) {
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: const <RelationMeaning>[RelationMeaning.searchIncomplete()],
        isComplete: false,
      );
    }

    // Fast path: a target with no recorded links or unions cannot carry any
    // derived relation, and a center with no parent links cannot start a
    // lineage path to it. Claims still take their normal route.
    if (searchLimits.maxVisitedNodes >= 2 &&
        tree.parentLinksOfChild(targetId).isEmpty &&
        tree.parentLinksOfParent(targetId).isEmpty &&
        tree.unionsOf(targetId).isEmpty &&
        tree.parentLinksOfChild(centerId).isEmpty &&
        tree.claimsBetween(centerId, targetId).isEmpty) {
      return _undetermined(centerId, targetId);
    }

    final LineagePathEvaluation pathEvaluation = _pathRules.evaluateWithLimits(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
      limits: searchLimits,
      pathIndex: _pathIndex,
    );
    final RelationMeaning? lineage = _lineageRules.evaluate(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
    );
    final RelationMeaning? sibling = _siblingRules.evaluate(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
    );
    final List<RelationMeaning> derivedCandidates = <RelationMeaning>[
      ?lineage,
      ?sibling,
      ...pathEvaluation.meanings,
      ..._affinityRules.evaluateAll(
        tree: tree,
        centerId: centerId,
        targetId: targetId,
      ),
      ..._fosterRules.evaluateAll(
        tree: tree,
        centerId: centerId,
        targetId: targetId,
      ),
    ];
    final List<RelationClaim> relevantClaims =
        tree.claimsBetween(centerId, targetId).toList()
          ..sort((RelationClaim first, RelationClaim second) {
            final int specificity = _claimSpecificity(second)
                .compareTo(_claimSpecificity(first));
            if (specificity != 0) {
              return specificity;
            }
            return first.id.value.compareTo(second.id.value);
          });
    const EvidenceMerger merger = EvidenceMerger();
    final List<RelationMeaning> derivedMeanings = merger.merge(
      derivedCandidates,
    );
    final Map<RelationCode, RelationMeaning> meaningsByCode =
        <RelationCode, RelationMeaning>{
          for (final RelationMeaning meaning in derivedMeanings)
            meaning.code: meaning,
        };
    // A single compatible specific sibling declaration refines a generic
    // derived sibling proof (for example a shared mother while both fathers
    // are still unknown) into one meaning with the chosen type. Third-party
    // declarations may refine the same generic proof through the parent-slot
    // constraint index. The actual SiblingEvidence stays the proof, direct
    // declarations stay sources, third-party declarations stay provenance ids,
    // and ClaimRules.assess keeps every stored claim status unchanged. Two
    // different specific types are never guessed between.
    final RelationCode? genericSiblingCode = _genericDerivedSiblingCode(
      derivedMeanings,
    );
    final Map<RelationCode, Set<ClaimId>> directRefinements =
        <RelationCode, Set<ClaimId>>{};
    if (genericSiblingCode != null) {
      for (final RelationClaim claim in relevantClaims) {
        if (claim.status == ClaimStatus.underReview) {
          continue;
        }
        final RelationCode? refined = ClaimRules.specificSiblingRefinementFor(
          claim: claim,
          derivedCode: genericSiblingCode,
        );
        if (refined != null) {
          directRefinements
              .putIfAbsent(refined, () => <ClaimId>{})
              .add(claim.id);
        }
      }
      final RelationMeaning? genericMeaning =
          meaningsByCode[genericSiblingCode];
      final RelationEvidence? genericEvidence = genericMeaning?.evidence;
      if (genericMeaning != null && genericEvidence is SiblingEvidence) {
        SiblingConstraintRefinement? thirdParty =
            SiblingConstraintIndex.forTree(tree).refinementFor(
              centerId: centerId,
              targetId: targetId,
              evidence: genericEvidence,
            );
        if (thirdParty != null) {
          final RelationCode? thirdPartyCode = _siblingCodeForKind(
            thirdParty.kind,
            tree.personById(targetId)?.sex,
          );
          if (directRefinements.length == 1 &&
              thirdPartyCode != null &&
              _siblingKindForCode(directRefinements.keys.single) ==
                  thirdParty.kind) {
            // Same sibling type: keep F13's direct code (including its sex
            // handling) and merge the third-party provenance ids.
            directRefinements.values.single.addAll(
              thirdParty.supportingClaimIds,
            );
          } else if (directRefinements.isEmpty && thirdPartyCode != null) {
            directRefinements[thirdPartyCode] = <ClaimId>{
              ...thirdParty.supportingClaimIds,
            };
          } else if (directRefinements.isNotEmpty) {
            // A different type from the third party (or conflicting direct
            // types): cancel refinement and leave the direct declarations to
            // the ordinary claim loop below.
            directRefinements.clear();
            thirdParty = null;
          }
        }
      }
    }
    final RelationCode? siblingRefinementCode = directRefinements.length == 1
        ? directRefinements.keys.single
        : null;
    if (genericSiblingCode != null && siblingRefinementCode != null) {
      final RelationMeaning? generic = meaningsByCode.remove(
        genericSiblingCode,
      );
      if (generic != null) {
        meaningsByCode[siblingRefinementCode] = RelationMeaning.merged(
          code: siblingRefinementCode,
          evidences: generic.evidences,
          claims: generic.claims,
          supportingClaimIds: directRefinements[siblingRefinementCode]!,
        );
      }
    }
    // Supporting codes are re-evaluated against the meanings accumulated so far
    // (derived and refined ones first, then claim-created ones), so a more
    // specific claim can merge into a compatible meaning instead of producing a
    // second connection for the same pair.
    final List<RelationClaim> pendingClaims = <RelationClaim>[];
    for (final RelationClaim claim in relevantClaims) {
      if (claim.status == ClaimStatus.underReview) {
        pendingClaims.add(claim);
        continue;
      }
      final RelationCode claimedCode = ClaimRules.codeFor(claim.relation);
      final RelationCode? supportingCode = ClaimRules.supportingCodeFor(
        claim,
        meaningsByCode.keys.toList(),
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

    final bool hasConfirmedNamed = meaningsByCode.values.any(
      (RelationMeaning meaning) =>
          meaning.evidences.any((RelationEvidence e) => e is! ClaimEvidence),
    );
    if (hasConfirmedNamed) {
      final List<RelationMeaning> ranked = const RelationRanker().rank(
        meaningsByCode.values,
      );
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: ranked,
        isComplete: pathEvaluation.isComplete,
        pendingClaims: pendingClaims,
      );
    }

    // F7 fallback: when no named derived relation exists (claim-only meanings
    // do not hide a confirmed composed path), and never for the center itself
    // (handled above). Its limits are separate from the lineage-path search.
    // When the lineage search is incomplete, a non-canonical composed route
    // (through a marriage or a turn-around parent route) is still proven,
    // while a pure canonical lineage shape keeps searchIncomplete.
    final ComposedPathSearch composedSearch = _composedSearchFor(centerId);
    final ComposedPathEvidence? composedEvidence = composedSearch.evidenceFor(
      targetId,
    );
    if (composedEvidence != null &&
        (!pathEvaluation.isComplete
            ? !_isCanonicalLineageShape(composedEvidence)
            : true)) {
      meaningsByCode[RelationCode.composedPath] = RelationMeaning.proven(
        code: RelationCode.composedPath,
        evidence: composedEvidence,
      );
      final List<RelationMeaning> ranked = const RelationRanker().rank(
        meaningsByCode.values,
      );
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: ranked,
        isComplete: pathEvaluation.isComplete,
        pendingClaims: pendingClaims,
      );
    }
    if (meaningsByCode.isNotEmpty) {
      final List<RelationMeaning> ranked = const RelationRanker().rank(
        meaningsByCode.values,
      );
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: ranked,
        isComplete: pathEvaluation.isComplete,
        pendingClaims: pendingClaims,
      );
    }
    if (!pathEvaluation.isComplete || !composedSearch.isComplete) {
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: const <RelationMeaning>[RelationMeaning.searchIncomplete()],
        isComplete: false,
        pendingClaims: pendingClaims,
      );
    }
    // F18 baseline-first: only an exact complete undetermined baseline with
    // no pending claim and no direct claim in either direction may use the
    // claim-derived sibling bridge layer. Every other baseline result is
    // returned literally above, so named relations, counters, F7, affinity
    // and direct claims keep their exact behavior.
    if (pendingClaims.isNotEmpty ||
        tree.claimsBetween(centerId, targetId).isNotEmpty ||
        tree.claimsBetween(targetId, centerId).isNotEmpty) {
      return _undetermined(centerId, targetId, pendingClaims: pendingClaims);
    }
    final ClaimLineagePathEvaluation claimPathEvaluation = _claimPathRules
        .evaluateWithLimits(
          tree: tree,
          centerId: centerId,
          targetId: targetId,
          limits: searchLimits,
          pathIndex: _pathIndex,
        );
    if (claimPathEvaluation.meanings.isNotEmpty) {
      final List<RelationMeaning> ranked = const RelationRanker().rank(
        claimPathEvaluation.meanings,
      );
      return KinshipResolution(
        centerId: centerId,
        targetId: targetId,
        meanings: ranked,
        isComplete: claimPathEvaluation.isComplete,
        pendingClaims: pendingClaims,
      );
    }
    if (!claimPathEvaluation.isComplete) {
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

  ComposedPathSearch _composedSearchFor(PersonId centerId) {
    final ComposedPathSearch? cached = _composedSearch;
    if (cached != null && _composedSearchCenterId == centerId) {
      return cached;
    }
    final ComposedPathSearch built = _composedRules.search(
      tree: tree,
      centerId: centerId,
      limits: searchLimits,
    );
    _composedSearch = built;
    _composedSearchCenterId = centerId;
    _composedSearchBuildCount++;
    return built;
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

int _claimSpecificity(RelationClaim claim) {
  int score = 0;
  switch (claim.relation) {
    case ClaimRelation.fullBrother:
    case ClaimRelation.fullSister:
    case ClaimRelation.fullSiblingUnspecified:
    case ClaimRelation.paternalBrother:
    case ClaimRelation.paternalSister:
    case ClaimRelation.paternalSiblingUnspecified:
    case ClaimRelation.maternalBrother:
    case ClaimRelation.maternalSister:
    case ClaimRelation.maternalSiblingUnspecified:
      score += 4;
    case ClaimRelation.brotherUnspecified:
    case ClaimRelation.sisterUnspecified:
    case ClaimRelation.siblingUnspecified:
      score += 0;
    case ClaimRelation.paternalUncle:
    case ClaimRelation.paternalAunt:
    case ClaimRelation.fatherSiblingUnspecified:
    case ClaimRelation.maternalUncle:
    case ClaimRelation.maternalAunt:
    case ClaimRelation.motherSiblingUnspecified:
      score += 1;
  }
  switch (claim.relation) {
    case ClaimRelation.fullBrother:
    case ClaimRelation.paternalBrother:
    case ClaimRelation.maternalBrother:
    case ClaimRelation.brotherUnspecified:
    case ClaimRelation.fullSister:
    case ClaimRelation.paternalSister:
    case ClaimRelation.maternalSister:
    case ClaimRelation.sisterUnspecified:
    case ClaimRelation.paternalUncle:
    case ClaimRelation.maternalUncle:
    case ClaimRelation.paternalAunt:
    case ClaimRelation.maternalAunt:
      score += 2;
    case ClaimRelation.fullSiblingUnspecified:
    case ClaimRelation.paternalSiblingUnspecified:
    case ClaimRelation.maternalSiblingUnspecified:
    case ClaimRelation.siblingUnspecified:
    case ClaimRelation.fatherSiblingUnspecified:
    case ClaimRelation.motherSiblingUnspecified:
      score += 0;
  }
  return score;
}

SiblingKind? _siblingKindForCode(RelationCode code) {
  return switch (code) {
    RelationCode.fullBrother ||
    RelationCode.fullSister ||
    RelationCode.fullSiblingUnspecified => SiblingKind.full,
    RelationCode.paternalBrother ||
    RelationCode.paternalSister ||
    RelationCode.paternalSiblingUnspecified => SiblingKind.paternal,
    RelationCode.maternalBrother ||
    RelationCode.maternalSister ||
    RelationCode.maternalSiblingUnspecified => SiblingKind.maternal,
    _ => null,
  };
}

RelationCode? _siblingCodeForKind(SiblingKind kind, PersonSex? targetSex) {
  return switch (kind) {
    SiblingKind.full => switch (targetSex) {
      PersonSex.male => RelationCode.fullBrother,
      PersonSex.female => RelationCode.fullSister,
      null => RelationCode.fullSiblingUnspecified,
    },
    SiblingKind.paternal => switch (targetSex) {
      PersonSex.male => RelationCode.paternalBrother,
      PersonSex.female => RelationCode.paternalSister,
      null => RelationCode.paternalSiblingUnspecified,
    },
    SiblingKind.maternal => switch (targetSex) {
      PersonSex.male => RelationCode.maternalBrother,
      PersonSex.female => RelationCode.maternalSister,
      null => RelationCode.maternalSiblingUnspecified,
    },
    SiblingKind.unspecified => null,
  };
}

RelationCode? _genericDerivedSiblingCode(
  Iterable<RelationMeaning> derivedMeanings,
) {
  for (final RelationMeaning meaning in derivedMeanings) {
    final RelationEvidence? primary = meaning.evidence;
    if (primary is SiblingEvidence &&
        primary.kind == SiblingKind.unspecified &&
        _isGenericSiblingCode(meaning.code)) {
      return meaning.code;
    }
  }
  return null;
}

bool _isGenericSiblingCode(RelationCode code) =>
    code == RelationCode.brotherUnspecified ||
    code == RelationCode.sisterUnspecified ||
    code == RelationCode.siblingUnspecified;

bool _isCanonicalLineageShape(ComposedPathEvidence evidence) {
  // A canonical lineage path climbs only (toParent)*, optionally turns once
  // through a compressed sibling step, and then descends only (toChild)*.
  // Spouses, or a turn-around child-then-parent route, are not canonical.
  int phase = 0;
  int siblingCount = 0;
  for (final ComposedPathStep step in evidence.steps) {
    switch (step.kind) {
      case ComposedPathStepKind.toParent:
        if (phase > 0) {
          return false;
        }
      case ComposedPathStepKind.toChild:
        phase = 1;
      case ComposedPathStepKind.sibling:
        if (phase > 0) {
          return false;
        }
        siblingCount++;
        if (siblingCount > 1) {
          return false;
        }
        phase = 1;
      case ComposedPathStepKind.spouse:
        return false;
    }
  }
  return true;
}

List<RelationClaim> _sortedUniqueClaims(Iterable<RelationClaim> claims) {
  if (claims.isEmpty) {
    return const <RelationClaim>[];
  }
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
