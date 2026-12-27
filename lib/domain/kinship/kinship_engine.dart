import '../family/family_tree.dart';
import '../family/person.dart';
import 'relation_code.dart';
import 'relation_meaning.dart';
import 'rules/lineage_rules.dart';
import 'rules/sibling_rules.dart';

/// Result of resolving kinship meanings for one center/target pair.
///
/// [meanings] is immutable and always non-empty. At this stage it contains
/// exactly one proven meaning, or a single [RelationCode.undetermined] meaning
/// with no evidence. Later resolution stages extend the list with additional
/// distinct meanings without changing this contract.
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
/// This stage covers confirmed biological direct lineage and siblings,
/// including the reverse direction when the center changes. Spouses, claims,
/// grandparents, uncles and in-laws belong to later plan items.
class KinshipEngine {
  KinshipEngine(this.tree);

  final FamilyTree tree;

  static const LineageRules _lineageRules = LineageRules();
  static const SiblingRules _siblingRules = SiblingRules();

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

    final RelationMeaning? meaning =
        _lineageRules.evaluate(
          tree: tree,
          centerId: centerId,
          targetId: targetId,
        ) ??
        _siblingRules.evaluate(
          tree: tree,
          centerId: centerId,
          targetId: targetId,
        );

    if (meaning == null) {
      return _undetermined(centerId, targetId);
    }
    return KinshipResolution(
      centerId: centerId,
      targetId: targetId,
      meanings: <RelationMeaning>[meaning],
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
