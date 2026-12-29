import 'family_tree.dart';
import 'person.dart';

/// Record of one successful [FamilyTree.tryMergePeople] operation.
///
/// It keeps the pre-merge tree snapshot so a later split can restore both
/// records and their original links, claims, suspicions and owner card exactly
/// as they were. The record is an immutable value; it never mutates either
/// tree.
class MergeRecord {
  const MergeRecord({
    required this.keptPersonId,
    required this.duplicatePersonId,
    required this.previousTree,
  });

  /// Surviving person identifier after the merge.
  final PersonId keptPersonId;

  /// Person identifier that was folded into [keptPersonId].
  final PersonId duplicatePersonId;

  /// The complete tree state immediately before the merge was applied.
  final FamilyTree previousTree;

  @override
  bool operator ==(Object other) =>
      other is MergeRecord &&
      other.keptPersonId == keptPersonId &&
      other.duplicatePersonId == duplicatePersonId &&
      other.previousTree == previousTree;

  @override
  int get hashCode =>
      Object.hash(keptPersonId, duplicatePersonId, previousTree);
}
