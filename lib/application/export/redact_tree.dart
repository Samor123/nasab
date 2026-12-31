import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';

/// Privacy mode used when preparing a tree for an exported image.
enum ExportPrivacyMode {
  /// Hide living people and people with unknown life status.
  redactLivingAndUnknown,

  /// Export every visible profile field without redaction.
  includeAll,
}

/// Controls which profile fields are removed before an image is shared.
class ExportRedactionPolicy {
  const ExportRedactionPolicy({
    this.mode = ExportPrivacyMode.redactLivingAndUnknown,
    this.redactPhotos = true,
    this.redactPlaces = true,
    this.redactNotes = true,
  });

  final ExportPrivacyMode mode;
  final bool redactPhotos;
  final bool redactPlaces;
  final bool redactNotes;

  /// The default policy required by the privacy rules: living people and people
  /// with unknown status are hidden.
  static const ExportRedactionPolicy standard = ExportRedactionPolicy();

  /// Returns true when [person] must be hidden in a shared image.
  bool isPrivate(Person person) {
    if (mode == ExportPrivacyMode.includeAll) {
      return false;
    }
    return person.lifeStatus != PersonLifeStatus.deceased;
  }

  @override
  bool operator ==(Object other) =>
      other is ExportRedactionPolicy &&
      other.mode == mode &&
      other.redactPhotos == redactPhotos &&
      other.redactPlaces == redactPlaces &&
      other.redactNotes == redactNotes;

  @override
  int get hashCode =>
      Object.hash(mode, redactPhotos, redactPlaces, redactNotes);
}

/// A family tree whose private profile fields have been removed for sharing.
///
/// The type is an alias for [FamilyTree]: links, identities and occurrence
/// structure stay intact so the existing layout engine can render the redacted
/// tree without a second code path.
typedef RedactedTree = FamilyTree;

/// Neutral placeholder used in place of a private person's display name.
const String redactedPersonLabel = 'Private person';

/// Returns a copy of [tree] in which living and unknown-status people have their
/// names, dates, places, notes and photo references removed.
///
/// Deceased people are preserved unchanged. The tree identity, links, unions,
/// claims and duplicate suspicions are preserved so the exported image keeps the
/// family structure without leaking private facts. Merge-record deltas are
/// dropped entirely because they carry pre-merge profile snapshots.
FamilyTree redactTree(
  FamilyTree tree, {
  ExportRedactionPolicy policy = ExportRedactionPolicy.standard,
}) {
  if (policy.mode == ExportPrivacyMode.includeAll &&
      !policy.redactPhotos &&
      !policy.redactPlaces &&
      !policy.redactNotes) {
    return tree;
  }

  final List<Person> redactedPeople = <Person>[
    for (final Person person in tree.people)
      if (policy.isPrivate(person))
        Person(
          id: person.id,
          displayName: redactedPersonLabel,
          sex: null,
          lifeStatus: PersonLifeStatus.unknown,
          photoRef: policy.redactPhotos ? null : person.photoRef,
          birthPlace: policy.redactPlaces ? null : person.birthPlace,
          deathPlace: policy.redactPlaces ? null : person.deathPlace,
          residence: policy.redactPlaces ? null : person.residence,
          bio: policy.redactNotes ? null : person.bio,
          notes: policy.redactNotes ? null : person.notes,
        )
      else
        person,
  ];

  return FamilyTree.fromIllustrativeParts(
    id: tree.id,
    name: tree.name,
    ownerId: tree.ownerId,
    people: redactedPeople,
    parentLinks: tree.parentLinks,
    unions: tree.unions,
    breastfeedingLinks: tree.breastfeedingLinks,
    claims: tree.claims,
    duplicateSuspicions: tree.duplicateSuspicions,
    mergeRecords: const [],
  );
}
