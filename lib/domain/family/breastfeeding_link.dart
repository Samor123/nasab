import 'person.dart';

/// A breastfeeding (rada'a) link between a child and a wet-nurse.
///
/// Breastfeeding establishes mahram ties equivalent to biological lineage and
/// affinity, but it is never biological parenthood and never enters lineage
/// derivation or the parent/child graph. It is recorded and verified by the
/// user; the domain does not invent it.
class BreastfeedingLink {
  const BreastfeedingLink({
    required this.childId,
    required this.wetNurseId,
  });

  final PersonId childId;
  final PersonId wetNurseId;

  /// Whether this link creates mahram ties (always true for breastfeeding).
  bool get establishesMahram => true;

  /// Breastfeeding never confers biological lineage.
  bool get establishesBiologicalLineage => false;

  @override
  bool operator ==(Object other) =>
      other is BreastfeedingLink &&
      other.childId == childId &&
      other.wetNurseId == wetNurseId;

  @override
  int get hashCode => Object.hash(childId, wetNurseId);

  @override
  String toString() =>
      'BreastfeedingLink(${wetNurseId.value} breastfed ${childId.value})';
}