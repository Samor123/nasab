import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Priority tier of one proven relation from the center's perspective.
///
/// The order follows the product review: current direct links first, then
/// closest lineage, then current in-laws of one marriage, then current
/// compound affinity, then relations proven only through historical unions,
/// and finally declaration-only claims without confirmed evidence. Ties inside
/// a tier are resolved by distance and then by the stable [RelationCode]
/// declaration order, never by input order.
enum RelationTier {
  /// Current direct relation: parent, child, sibling or current spouse.
  direct,

  /// Confirmed blood relation beyond the direct circle, ordered by distance.
  blood,

  /// Current in-law through one marriage (sibling's spouse, child's spouse).
  affinity,

  /// Current compound affinity through two overlapping current marriages.
  compoundAffinity,

  /// Affinity proven only through one or more ended or historical unions.
  historical,

  /// Declaration-only meaning with no confirmed evidence yet.
  declared,

  /// Confirmed fallback path emitted only when no named relation exists.
  composed,
}

/// Deterministic sort key of one proven relation meaning.
class RelationPriority implements Comparable<RelationPriority> {
  const RelationPriority({
    required this.tier,
    required this.distance,
    required this.code,
  });

  final RelationTier tier;

  /// Closeness measure: lineage path length, or a fixed value per evidence
  /// shape for direct and affinity relations.
  final int distance;

  final RelationCode code;

  @override
  int compareTo(RelationPriority other) {
    final bool declared = tier == RelationTier.declared;
    final bool otherDeclared = other.tier == RelationTier.declared;
    if (declared != otherDeclared) {
      return declared ? 1 : -1;
    }
    int order = distance.compareTo(other.distance);
    if (order != 0) {
      return order;
    }
    order = tier.index.compareTo(other.tier.index);
    if (order != 0) {
      return order;
    }
    return code.index.compareTo(other.code.index);
  }

  @override
  bool operator ==(Object other) =>
      other is RelationPriority &&
      other.tier == tier &&
      other.distance == distance &&
      other.code == code;

  @override
  int get hashCode => Object.hash(tier, distance, code);

  @override
  String toString() =>
      'RelationPriority(${tier.name}, distance $distance, ${code.code})';
}

/// Ranks multiple proven meanings of one pair into a deterministic display
/// order without losing any meaning or its evidence.
class RelationRanker {
  const RelationRanker();

  static const Set<RelationCode> _directBloodCodes = <RelationCode>{
    RelationCode.father,
    RelationCode.mother,
    RelationCode.son,
    RelationCode.daughter,
    RelationCode.childUnspecified,
    RelationCode.fullBrother,
    RelationCode.fullSister,
    RelationCode.fullSiblingUnspecified,
    RelationCode.paternalBrother,
    RelationCode.paternalSister,
    RelationCode.paternalSiblingUnspecified,
    RelationCode.maternalBrother,
    RelationCode.maternalSister,
    RelationCode.maternalSiblingUnspecified,
    RelationCode.brotherUnspecified,
    RelationCode.sisterUnspecified,
    RelationCode.siblingUnspecified,
  };

  /// Computes the priority of one proven [meaning].
  ///
  /// Throws [ArgumentError] for an unproven meaning
  /// ([RelationMeaning.undetermined] or [RelationMeaning.searchIncomplete]);
  /// callers handle those special results separately.
  RelationPriority priorityOf(RelationMeaning meaning) {
    final RelationEvidence? primary = meaning.evidence;
    if (primary == null) {
      throw ArgumentError.value(
        meaning,
        'meaning',
        'unproven meanings have no relation priority',
      );
    }
    final RelationCode code = meaning.code;
    final RelationTier tier;
    final int distance;
    if (primary is ClaimEvidence) {
      tier = RelationTier.declared;
      distance = 0;
    } else if (primary is SpouseEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.direct
          : RelationTier.historical;
      distance = 1;
    } else if (primary is DirectLineageEvidence) {
      tier = RelationTier.direct;
      distance = 1;
    } else if (primary is FosterLinkEvidence) {
      tier = RelationTier.direct;
      distance = 1;
    } else if (primary is SiblingEvidence) {
      tier = RelationTier.direct;
      distance = 2;
    } else if (primary is LineagePathEvidence) {
      tier = _directBloodCodes.contains(code)
          ? RelationTier.direct
          : RelationTier.blood;
      distance = primary.steps.length;
    } else if (primary is ClaimDerivedLineageEvidence) {
      tier = RelationTier.blood;
      distance = primary.distance;
    } else if (primary is SiblingSpouseEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 3;
    } else if (primary is ChildSpouseEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 2;
    } else if (primary is SpousesSiblingSpouseEvidence) {
      final bool isCurrent =
          primary.centerUnion.preservesAffinityTitle &&
          primary.siblingUnion.preservesAffinityTitle;
      tier = isCurrent
          ? RelationTier.compoundAffinity
          : RelationTier.historical;
      distance = 4;
    } else if (primary is CoWifeEvidence) {
      final bool isCurrent =
          primary.centerUnion.preservesAffinityTitle &&
          primary.targetUnion.preservesAffinityTitle;
      tier = isCurrent
          ? RelationTier.compoundAffinity
          : RelationTier.historical;
      distance = 2;
    } else if (primary is SpouseParentEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 2;
    } else if (primary is SpouseSiblingEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 3;
    } else if (primary is ParentSpouseEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 2;
    } else if (primary is StepChildEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 2;
    } else if (primary is GrandchildSpouseEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 3;
    } else if (primary is SpouseGrandparentEvidence) {
      tier = primary.union.preservesAffinityTitle
          ? RelationTier.affinity
          : RelationTier.historical;
      distance = 3;
    } else if (primary is SharedChildrenEvidence) {
      tier = RelationTier.affinity;
      distance = 2;
    } else if (primary is ComposedPathEvidence) {
      tier = RelationTier.composed;
      distance = primary.steps.length;
    } else {
      tier = RelationTier.declared;
      distance = 0;
    }
    return RelationPriority(tier: tier, distance: distance, code: code);
  }

  /// Returns a new immutable list ordered by [priorityOf].
  ///
  /// Equal priorities are broken by canonical evidence order and claim ids so
  /// the order never depends on input order. Any unproven special meanings are
  /// kept after the proven ones in code declaration order.
  List<RelationMeaning> rank(Iterable<RelationMeaning> meanings) {
    final List<RelationMeaning> proven = <RelationMeaning>[];
    final List<RelationMeaning> unproven = <RelationMeaning>[];
    for (final RelationMeaning meaning in meanings) {
      if (meaning.isProven) {
        proven.add(meaning);
      } else {
        unproven.add(meaning);
      }
    }
    proven.sort((RelationMeaning first, RelationMeaning second) {
      final int order = priorityOf(first).compareTo(priorityOf(second));
      if (order != 0) {
        return order;
      }
      return _compareTieBreak(first, second);
    });
    unproven.sort(
      (RelationMeaning first, RelationMeaning second) =>
          first.code.index.compareTo(second.code.index),
    );
    return List<RelationMeaning>.unmodifiable(<RelationMeaning>[
      ...proven,
      ...unproven,
    ]);
  }
}

int _compareTieBreak(RelationMeaning first, RelationMeaning second) {
  final int evidenceOrder = _compareEvidenceLists(
    first.evidences,
    second.evidences,
  );
  if (evidenceOrder != 0) {
    return evidenceOrder;
  }
  final int claimCountOrder = first.claims.length.compareTo(
    second.claims.length,
  );
  if (claimCountOrder != 0) {
    return claimCountOrder;
  }
  for (int index = 0; index < first.claims.length; index++) {
    final int order = first.claims[index].id.value.compareTo(
      second.claims[index].id.value,
    );
    if (order != 0) {
      return order;
    }
  }
  return 0;
}

int _compareEvidenceLists(
  List<RelationEvidence> first,
  List<RelationEvidence> second,
) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = compareRelationEvidence(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}
