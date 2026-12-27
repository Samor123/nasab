import 'person.dart';

/// Stable identifier of one relation claim inside a family tree.
class ClaimId {
  ClaimId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) => other is ClaimId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ClaimId($value)';
}

/// Relational assertion a user can record before the underlying links exist.
///
/// A claim never creates placeholder people or shared unknown parents. It is
/// kept beside the real persons it mentions and either remains a declaration,
/// merges with confirmed evidence of the same meaning, or waits under review
/// when it contradicts recorded facts.
enum ClaimRelation {
  fullBrother,
  fullSister,
  fullSiblingUnspecified,
  paternalBrother,
  paternalSister,
  paternalSiblingUnspecified,
  maternalBrother,
  maternalSister,
  maternalSiblingUnspecified,
  brotherUnspecified,
  sisterUnspecified,
  siblingUnspecified,
  paternalUncle,
  paternalAunt,
  fatherSiblingUnspecified,
  maternalUncle,
  maternalAunt,
  motherSiblingUnspecified,
}

/// Origin of a relation claim.
enum ClaimSource { userEntered, imported }

/// Verification state of a relation claim.
///
/// - [declared]: recorded assertion not yet backed by confirmed links.
/// - [verified]: confirmed evidence currently supports it and the display
///   merges the claim source with that evidence instead of repeating it.
/// - [underReview]: contradicts recorded confirmed facts; no relation is
///   derived from the disputed assertion until the conflict is resolved.
/// - [needsConfirmation]: retained declaration whose supporting evidence was
///   later retracted; the user is asked whether it is still true.
enum ClaimStatus { declared, verified, underReview, needsConfirmation }

/// One explicit relation claim stored inside one family tree.
///
/// [subjectId] is the perspective owner, [relativeId] is the claimed relative
/// and [relation] is what the relative is to the subject. Both identifiers are
/// local to the same tree. A claim is immutable; tree edits return a new tree
/// with an updated [status].
class RelationClaim {
  const RelationClaim({
    required this.id,
    required this.subjectId,
    required this.relativeId,
    required this.relation,
    this.source = ClaimSource.userEntered,
    this.status = ClaimStatus.declared,
  });

  final ClaimId id;
  final PersonId subjectId;
  final PersonId relativeId;
  final ClaimRelation relation;
  final ClaimSource source;
  final ClaimStatus status;

  RelationClaim copyWith({
    PersonId? subjectId,
    PersonId? relativeId,
    ClaimRelation? relation,
    ClaimSource? source,
    ClaimStatus? status,
  }) {
    return RelationClaim(
      id: id,
      subjectId: subjectId ?? this.subjectId,
      relativeId: relativeId ?? this.relativeId,
      relation: relation ?? this.relation,
      source: source ?? this.source,
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RelationClaim &&
      other.id == id &&
      other.subjectId == subjectId &&
      other.relativeId == relativeId &&
      other.relation == relation &&
      other.source == source &&
      other.status == status;

  @override
  int get hashCode =>
      Object.hash(id, subjectId, relativeId, relation, source, status);

  @override
  String toString() =>
      'RelationClaim(${id.value}: ${subjectId.value} -> '
      '${relativeId.value} ${relation.name}/${status.name})';
}

String _validateIdentifier(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', 'identifier must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      'identifier must not have leading or trailing whitespace',
    );
  }
  return value;
}
