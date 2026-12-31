import 'dart:convert';

import '../../domain/family/breastfeeding_link.dart';
import '../../domain/family/claim.dart';
import '../../domain/family/duplicate_suspicion.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/merge_record.dart';
import '../../domain/family/partial_date.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';

/// Serializes [FamilyTree] aggregates to/from JSON maps for portable backups.
///
/// The format is versioned via [BackupManifest.formatVersion]; changes must
/// bump the version and add a migration in the restore path (N30).
class BackupSerializer {
  const BackupSerializer();

  Map<String, dynamic> serializeTree(FamilyTree tree) {
    return <String, dynamic>{
      'id': tree.id.value,
      'name': tree.name,
      'ownerId': tree.ownerId?.value,
      'people': tree.people.map(_personToJson).toList(),
      'parentLinks': tree.parentLinks.map(_linkToJson).toList(),
      'unions': tree.unions.map(_unionToJson).toList(),
      'breastfeedingLinks': tree.breastfeedingLinks
          .map(_breastfeedingLinkToJson)
          .toList(),
      'claims': tree.claims.map(_claimToJson).toList(),
      'duplicateSuspicions': tree.duplicateSuspicions
          .map(_suspicionToJson)
          .toList(),
      'mergeRecords': tree.mergeRecords.map(_mergeRecordToJson).toList(),
    };
  }

  FamilyTree deserializeTree(Map<String, dynamic> json) {
    final List<Person> people = (json['people'] as List<dynamic>)
        .map((dynamic e) => _personFromJson(e as Map<String, dynamic>))
        .toList();
    final List<ParentLink> links = (json['parentLinks'] as List<dynamic>)
        .map((dynamic e) => _linkFromJson(e as Map<String, dynamic>))
        .toList();
    final List<UnionPeriod> unions = (json['unions'] as List<dynamic>)
        .map((dynamic e) => _unionFromJson(e as Map<String, dynamic>))
        .toList();
    final List<BreastfeedingLink> breastfeedingLinks =
        ((json['breastfeedingLinks'] as List<dynamic>?) ?? const <dynamic>[])
            .map(
              (dynamic e) =>
                  _breastfeedingLinkFromJson(e as Map<String, dynamic>),
            )
            .toList();
    final List<RelationClaim> claims = (json['claims'] as List<dynamic>)
        .map((dynamic e) => _claimFromJson(e as Map<String, dynamic>))
        .toList();
    final List<DuplicateSuspicion> suspicions =
        (json['duplicateSuspicions'] as List<dynamic>)
            .map((dynamic e) => _suspicionFromJson(e as Map<String, dynamic>))
            .toList();
    final List<MergeRecord> mergeRecords =
        (json['mergeRecords'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => _mergeRecordFromJson(e as Map<String, dynamic>))
            .toList();
    // Structural/illustrative reconstruction only; the archive reader runs the
    // full ForbiddenUnionGate afterwards so forbidden unions keep their
    // dedicated classification instead of being reported as structural.
    return FamilyTree.fromIllustrativeParts(
      id: FamilyTreeId(json['id'] as String),
      name: json['name'] as String? ?? '',
      ownerId: json['ownerId'] == null
          ? null
          : PersonId(json['ownerId'] as String),
      people: people,
      parentLinks: links,
      unions: unions,
      breastfeedingLinks: breastfeedingLinks,
      claims: claims,
      duplicateSuspicions: suspicions,
      mergeRecords: mergeRecords,
    );
  }

  Map<String, dynamic> _personToJson(Person p) => <String, dynamic>{
    'id': p.id.value,
    'displayName': p.displayName,
    'sex': p.sex?.name,
    'lifeStatus': p.lifeStatus.name,
    'birthDate': _partialDateToJson(p.birthDate),
    'deathDate': _partialDateToJson(p.deathDate),
    'birthPlace': p.birthPlace,
    'deathPlace': p.deathPlace,
    'occupation': p.occupation,
    'education': p.education,
    'residence': p.residence,
    'bio': p.bio,
    'notes': p.notes,
    'photoRef': p.photoRef,
  };

  Person _personFromJson(Map<String, dynamic> j) => Person(
    id: PersonId(j['id'] as String),
    displayName: j['displayName'] as String,
    sex: j['sex'] == null
        ? null
        : PersonSex.values.firstWhere((e) => e.name == j['sex']),
    lifeStatus: PersonLifeStatus.values.firstWhere(
      (e) => e.name == (j['lifeStatus'] as String? ?? 'unknown'),
    ),
    birthDate: _partialDateFromJson(j['birthDate'] as Map<String, dynamic>?),
    deathDate: _partialDateFromJson(j['deathDate'] as Map<String, dynamic>?),
    birthPlace: j['birthPlace'] as String?,
    deathPlace: j['deathPlace'] as String?,
    occupation: j['occupation'] as String?,
    education: j['education'] as String?,
    residence: j['residence'] as String?,
    bio: j['bio'] as String?,
    notes: j['notes'] as String?,
    photoRef: j['photoRef'] as String?,
  );

  Map<String, dynamic>? _partialDateToJson(PartialDate? d) {
    if (d == null) return null;
    return <String, dynamic>{
      'year': d.year,
      'month': d.month,
      'day': d.day,
      'calendar': d.calendar.name,
      'rawValue': d.rawValue,
      'isApproximate': d.isApproximate,
    };
  }

  PartialDate? _partialDateFromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final int year = j['year'] as int;
    final int? month = j['month'] as int?;
    final int? day = j['day'] as int?;
    final CalendarSystem cal = (j['calendar'] as String?) == 'hijri'
        ? CalendarSystem.hijri
        : CalendarSystem.gregorian;
    final String? rawValue = j['rawValue'] as String?;
    final String? raw = rawValue == null || rawValue.trim().isEmpty
        ? null
        : rawValue;
    final bool approx = j['isApproximate'] as bool? ?? false;
    if (day != null && month != null) {
      return PartialDate.day(
        year,
        month,
        day,
        calendar: cal,
        isApproximate: approx,
        rawValue: raw,
      );
    }
    if (month != null) {
      return PartialDate.month(
        year,
        month,
        calendar: cal,
        isApproximate: approx,
        rawValue: raw,
      );
    }
    return PartialDate.year(
      year,
      calendar: cal,
      isApproximate: approx,
      rawValue: raw,
    );
  }

  Map<String, dynamic> _linkToJson(ParentLink l) => <String, dynamic>{
    'parentId': l.parentId.value,
    'childId': l.childId.value,
    'role': l.role.name,
    'type': l.type.name,
    'status': l.status.name,
  };

  ParentLink _linkFromJson(Map<String, dynamic> j) => ParentLink(
    parentId: PersonId(j['parentId'] as String),
    childId: PersonId(j['childId'] as String),
    role: ParentRole.values.firstWhere((e) => e.name == j['role']),
    type: ParentLinkType.values.firstWhere((e) => e.name == j['type']),
    status: ParentLinkStatus.values.firstWhere((e) => e.name == j['status']),
  );

  Map<String, dynamic> _unionToJson(UnionPeriod u) => <String, dynamic>{
    'id': u.id.value,
    'personAId': u.personAId.value,
    'personBId': u.personBId.value,
    'state': u.state.name,
    'consummation': u.consummation.name,
    'acknowledgedClaimIds': u.acknowledgedClaimIds
        .map((ClaimId id) => id.value)
        .toList(),
    'start': _partialDateToJson(u.start),
    'end': _partialDateToJson(u.end),
  };

  UnionPeriod _unionFromJson(Map<String, dynamic> j) => UnionPeriod(
    id: UnionId(j['id'] as String),
    personAId: PersonId(j['personAId'] as String),
    personBId: PersonId(j['personBId'] as String),
    state: UnionState.values.firstWhere(
      (e) => e.name == j['state'],
      orElse: () => UnionState.unknown,
    ),
    consummation: ConsummationStatus.values.firstWhere(
      (e) => e.name == (j['consummation'] as String? ?? 'unknown'),
      orElse: () => ConsummationStatus.unknown,
    ),
    acknowledgedClaimIds:
        ((j['acknowledgedClaimIds'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<String>()
            .map(ClaimId.new)
            .toList(growable: false),
    start: _partialDateFromJson(j['start'] as Map<String, dynamic>?),
    end: _partialDateFromJson(j['end'] as Map<String, dynamic>?),
  );

  Map<String, dynamic> _breastfeedingLinkToJson(BreastfeedingLink l) =>
      <String, dynamic>{
        'childId': l.childId.value,
        'wetNurseId': l.wetNurseId.value,
        'wetNurseHusbandId': l.wetNurseHusbandId?.value,
      };

  BreastfeedingLink _breastfeedingLinkFromJson(Map<String, dynamic> j) =>
      BreastfeedingLink(
        childId: PersonId(j['childId'] as String),
        wetNurseId: PersonId(j['wetNurseId'] as String),
        wetNurseHusbandId: j['wetNurseHusbandId'] == null
            ? null
            : PersonId(j['wetNurseHusbandId'] as String),
      );

  Map<String, dynamic> _claimToJson(RelationClaim c) => <String, dynamic>{
    'id': c.id.value,
    'subjectId': c.subjectId.value,
    'relativeId': c.relativeId.value,
    'relation': c.relation.name,
    'source': c.source.name,
    'status': c.status.name,
  };

  RelationClaim _claimFromJson(Map<String, dynamic> j) => RelationClaim(
    id: ClaimId(j['id'] as String),
    subjectId: PersonId(j['subjectId'] as String),
    relativeId: PersonId(j['relativeId'] as String),
    relation: ClaimRelation.values.firstWhere((e) => e.name == j['relation']),
    source: ClaimSource.values.firstWhere((e) => e.name == j['source']),
    status: ClaimStatus.values.firstWhere((e) => e.name == j['status']),
  );

  Map<String, dynamic> _suspicionToJson(DuplicateSuspicion s) =>
      <String, dynamic>{
        'id': s.id.value,
        'firstPersonId': s.firstPersonId.value,
        'secondPersonId': s.secondPersonId.value,
        'source': s.source.name,
      };

  DuplicateSuspicion _suspicionFromJson(Map<String, dynamic> j) =>
      DuplicateSuspicion(
        id: SuspicionId(j['id'] as String),
        firstPersonId: PersonId(j['firstPersonId'] as String),
        secondPersonId: PersonId(j['secondPersonId'] as String),
        source: SuspicionSource.values.firstWhere((e) => e.name == j['source']),
      );

  Map<String, dynamic> _mergeRecordToJson(MergeRecord r) => <String, dynamic>{
    'keptPersonId': r.keptPersonId.value,
    'duplicatePersonId': r.duplicatePersonId.value,
    'duplicatePerson': _personToJson(r.duplicatePerson),
    'duplicateOnlyParentLinks': r.duplicateOnlyParentLinks
        .map(_linkToJson)
        .toList(),
    'sharedParentLinks': r.sharedParentLinks.map(_linkToJson).toList(),
    'duplicateUnions': r.duplicateUnions.map(_unionToJson).toList(),
    'duplicateOnlyBreastfeedingLinks': r.duplicateOnlyBreastfeedingLinks
        .map(_breastfeedingLinkToJson)
        .toList(),
    'sharedBreastfeedingLinks': r.sharedBreastfeedingLinks
        .map(_breastfeedingLinkToJson)
        .toList(),
    'duplicateClaims': r.duplicateClaims.map(_claimToJson).toList(),
    'duplicateSuspicions': r.duplicateSuspicions.map(_suspicionToJson).toList(),
    'duplicateWasOwner': r.duplicateWasOwner,
  };

  MergeRecord _mergeRecordFromJson(Map<String, dynamic> j) {
    final PersonId kept = PersonId(j['keptPersonId'] as String);
    final PersonId duplicate = PersonId(j['duplicatePersonId'] as String);
    if (j['duplicatePerson'] == null &&
        j['previousTree'] is Map<String, dynamic>) {
      final FamilyTree previous = deserializeTree(
        j['previousTree'] as Map<String, dynamic>,
      );
      return MergeRecord.fromPreviousTree(
        previousTree: previous,
        keptPersonId: kept,
        duplicatePersonId: duplicate,
      );
    }
    List<T> listOf<T>(String key, T Function(Map<String, dynamic>) map) =>
        ((j[key] as List<dynamic>?) ?? const <dynamic>[])
            .map((dynamic e) => map(e as Map<String, dynamic>))
            .toList();
    return MergeRecord(
      keptPersonId: kept,
      duplicatePersonId: duplicate,
      duplicatePerson: _personFromJson(
        j['duplicatePerson'] as Map<String, dynamic>,
      ),
      duplicateOnlyParentLinks: listOf(
        'duplicateOnlyParentLinks',
        _linkFromJson,
      ),
      sharedParentLinks: listOf('sharedParentLinks', _linkFromJson),
      duplicateUnions: listOf('duplicateUnions', _unionFromJson),
      duplicateOnlyBreastfeedingLinks: listOf(
        'duplicateOnlyBreastfeedingLinks',
        _breastfeedingLinkFromJson,
      ),
      sharedBreastfeedingLinks: listOf(
        'sharedBreastfeedingLinks',
        _breastfeedingLinkFromJson,
      ),
      duplicateClaims: listOf('duplicateClaims', _claimFromJson),
      duplicateSuspicions: listOf('duplicateSuspicions', _suspicionFromJson),
      duplicateWasOwner: j['duplicateWasOwner'] as bool? ?? false,
    );
  }

  /// Public codec used by local persistence for the flat merge-record delta.
  Map<String, dynamic> encodeMergeRecord(MergeRecord record) =>
      _mergeRecordToJson(record);

  MergeRecord decodeMergeRecord(Map<String, dynamic> json) =>
      _mergeRecordFromJson(json);

  String encodeMergeRecordPayload(MergeRecord record) =>
      jsonEncode(_mergeRecordToJson(record));

  MergeRecord decodeMergeRecordPayload(String payload) =>
      _mergeRecordFromJson(jsonDecode(payload) as Map<String, dynamic>);
}
