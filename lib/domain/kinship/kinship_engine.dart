import '../family/family_tree.dart';
import '../family/person.dart';
import 'relation_code.dart';
import 'relation_meaning.dart';
import 'rules/affinity_rules.dart';
import 'rules/lineage_path_rules.dart';
import 'rules/lineage_rules.dart';
import 'rules/sibling_rules.dart';

/// Result of resolving kinship meanings for one center/target pair.
///
/// [meanings] is immutable and always non-empty. It contains one distinct
/// proven meaning per relation code found for the pair, ordered by
/// [RelationCode] declaration order, or a single [RelationCode.undetermined]
/// meaning with no evidence when no relation follows from the recorded links.
/// Later resolution stages attach ranking, merging and affinity without
/// changing this contract.
class KinshipResolution {
  KinshipResolution({
    required this.centerId,
    required this.targetId,
    required Iterable<RelationMeaning> meanings,
  }) : meanings = List<RelationMeaning>.unmodifiable(meanings) {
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

  /// First meaning in deterministic order; never throws for a valid result.
  RelationMeaning get primary => meanings.first;

  RelationCode get primaryCode => primary.code;

  bool get isUndetermined =>
      meanings.length == 1 && primary.code == RelationCode.undetermined;

  @override
  bool operator ==(Object other) =>
      other is KinshipResolution &&
      other.centerId == centerId &&
      other.targetId == targetId &&
      _listEquals(other.meanings, meanings);

  @override
  int get hashCode => Object.hash(centerId, targetId, Object.hashAll(meanings));

  @override
  String toString() =>
      'KinshipResolution(${centerId.value} -> ${targetId.value}: '
      '${meanings.map((RelationMeaning meaning) => meaning.code.code).join(', ')})';
}

/// Computes kinship meanings inside one [FamilyTree].
///
/// The engine is pure Dart and holds no UI, persistence or formatting state.
/// It resolves only identifiers from its own tree; the same identifier in
/// another tree is a different person. Both sides of a pair are evaluated in
/// the same tree, and an unknown identifier is rejected instead of being
/// guessed. Input order of people and links never affects the result.
///
/// Confirmed biological lineage resolves direct parents and children,
/// siblings, grandparents and further ancestors, grandchildren and further
/// descendants, siblings' descendants, paternal and maternal uncles and
/// aunts, cousins and further blood branches across generations, each with
/// role evidence. Explicit union records resolve current spouses and in-laws
/// and time-aware compound affinity (co-brothers-in-law, co-sisters-in-law
/// and co-wives) with their own evidence. Claims, conflict handling and
/// ranking belong to later plan items.
class KinshipEngine {
  KinshipEngine(this.tree);

  final FamilyTree tree;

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
    for (final RelationMeaning meaning in _pathRules.evaluateAll(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
    )) {
      meaningsByCode.putIfAbsent(meaning.code, () => meaning);
    }
    for (final RelationMeaning meaning in _affinityRules.evaluateAll(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
    )) {
      meaningsByCode.putIfAbsent(meaning.code, () => meaning);
    }

    if (meaningsByCode.isEmpty) {
      return _undetermined(centerId, targetId);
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

  KinshipResolution _undetermined(PersonId centerId, PersonId targetId) {
    return KinshipResolution(
      centerId: centerId,
      targetId: targetId,
      meanings: <RelationMeaning>[const RelationMeaning.undetermined()],
    );
  }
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
