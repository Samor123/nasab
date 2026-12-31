import 'person.dart';

/// A breastfeeding (rada'a) link between a child and a wet-nurse.
///
/// Breastfeeding establishes mahram ties equivalent to biological lineage and
/// affinity, but it is never biological parenthood and never enters lineage
/// derivation or the parent/child graph. It is recorded and verified by the
/// user; the domain does not invent it. [wetNurseHusbandId] optionally records
/// the husband whose milk the child was breastfed with (the milk father).
class BreastfeedingLink {
  const BreastfeedingLink({
    required this.childId,
    required this.wetNurseId,
    this.wetNurseHusbandId,
  });

  final PersonId childId;
  final PersonId wetNurseId;
  final PersonId? wetNurseHusbandId;

  /// Whether this link creates mahram ties (always true for breastfeeding).
  bool get establishesMahram => true;

  /// Breastfeeding never confers biological lineage.
  bool get establishesBiologicalLineage => false;

  BreastfeedingLink copyWith({
    PersonId? childId,
    PersonId? wetNurseId,
    PersonId? wetNurseHusbandId,
    bool clearWetNurseHusbandId = false,
  }) {
    return BreastfeedingLink(
      childId: childId ?? this.childId,
      wetNurseId: wetNurseId ?? this.wetNurseId,
      wetNurseHusbandId: clearWetNurseHusbandId
          ? null
          : wetNurseHusbandId ?? this.wetNurseHusbandId,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BreastfeedingLink &&
      other.childId == childId &&
      other.wetNurseId == wetNurseId &&
      other.wetNurseHusbandId == wetNurseHusbandId;

  @override
  int get hashCode => Object.hash(childId, wetNurseId, wetNurseHusbandId);

  @override
  String toString() =>
      'BreastfeedingLink(${wetNurseId.value} breastfed ${childId.value}'
      '${wetNurseHusbandId == null ? '' : ', milkFather=${wetNurseHusbandId!.value}'})';
}
