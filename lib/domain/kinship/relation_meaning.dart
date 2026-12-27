import 'relation_code.dart';
import 'relation_evidence.dart';

/// One derived meaning for a center/target pair with its supporting evidence.
///
/// A proven meaning always carries evidence and can never use
/// [RelationCode.undetermined]. Only [RelationMeaning.undetermined] has no
/// evidence. Later resolution stages may attach several distinct meanings to
/// one pair; each meaning keeps its own evidence.
class RelationMeaning {
  const RelationMeaning._({required this.code, required this.evidence});

  /// Creates a proven meaning with the records that prove it.
  factory RelationMeaning.proven({
    required RelationCode code,
    required RelationEvidence evidence,
  }) {
    if (code == RelationCode.undetermined) {
      throw ArgumentError.value(
        code,
        'code',
        'undetermined is not a proven meaning; use RelationMeaning.undetermined',
      );
    }
    return RelationMeaning._(code: code, evidence: evidence);
  }

  /// Creates the explicit no-relation meaning.
  const RelationMeaning.undetermined()
    : code = RelationCode.undetermined,
      evidence = null;

  final RelationCode code;
  final RelationEvidence? evidence;

  @override
  bool operator ==(Object other) =>
      other is RelationMeaning &&
      other.code == code &&
      other.evidence == evidence;

  @override
  int get hashCode => Object.hash(code, evidence);

  @override
  String toString() => 'RelationMeaning(${code.code}, $evidence)';
}
