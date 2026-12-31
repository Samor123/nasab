import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/family/breastfeeding_link.dart';
import '../../domain/family/claim.dart';
import '../../domain/family/duplicate_suspicion.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/merge_record.dart';
import '../../domain/family/partial_date.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../domain/ports/atomic_family_repository.dart';
import '../../domain/ports/family_repository.dart';
import '../backup/backup_serializer.dart';
import '../database/app_database.dart' as db;

/// Local encrypted implementation of [FamilyRepository] backed by drift.
class LocalFamilyRepository
    implements FamilyRepository, AtomicFamilyRepository {
  LocalFamilyRepository(this._db);

  final db.AppDatabase _db;

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async {
    final db.Tree? treeRow = await (_db.select(
      _db.trees,
    )..where((t) => t.id.equals(id.value))).getSingleOrNull();
    if (treeRow == null) {
      return null;
    }

    final List<db.PeopleData> personRows = await (_db.select(
      _db.people,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.ParentLink> linkRows = await (_db.select(
      _db.parentLinks,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.Union> unionRows = await (_db.select(
      _db.unions,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.Claim> claimRows = await (_db.select(
      _db.claims,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.DuplicateSuspicion> suspicionRows = await (_db.select(
      _db.duplicateSuspicions,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.BreastfeedingLink> breastfeedingRows = await (_db.select(
      _db.breastfeedingLinks,
    )..where((t) => t.treeId.equals(id.value))).get();
    final List<db.MergeRecord> mergeRecordRows =
        await (_db.select(_db.mergeRecords)
              ..where((t) => t.treeId.equals(id.value))
              ..orderBy([(t) => OrderingTerm.asc(t.seq)]))
            .get();
    const BackupSerializer serializer = BackupSerializer();
    final List<MergeRecord> mergeRecords = mergeRecordRows
        .map(
          (db.MergeRecord row) =>
              serializer.decodeMergeRecordPayload(row.payload),
        )
        .toList();

    final List<Person> people = personRows.map(_personFromRow).toList();
    final List<ParentLink> links = linkRows.map(_linkFromRow).toList();
    final List<UnionPeriod> unions = unionRows.map(_unionFromRow).toList();
    final List<BreastfeedingLink> breastfeedingLinks = breastfeedingRows
        .map(
          (db.BreastfeedingLink row) => BreastfeedingLink(
            childId: PersonId(row.childId),
            wetNurseId: PersonId(row.wetNurseId),
            wetNurseHusbandId: row.wetNurseHusbandId == null
                ? null
                : PersonId(row.wetNurseHusbandId!),
          ),
        )
        .toList();
    final List<RelationClaim> claims = claimRows.map(_claimFromRow).toList();
    final List<DuplicateSuspicion> suspicions = suspicionRows
        .map(_suspicionFromRow)
        .toList();

    // fromLegacyParts validates structure and audits union mahram issues
    // without making a legacy tree unreadable; invalid legacy records stay on
    // disk and are flagged for review instead of being silently deleted.
    return FamilyTree.fromLegacyParts(
      id: id,
      name: treeRow.name ?? '',
      ownerId: treeRow.ownerId == null ? null : PersonId(treeRow.ownerId!),
      people: people,
      parentLinks: links,
      unions: unions,
      breastfeedingLinks: breastfeedingLinks,
      claims: claims,
      duplicateSuspicions: suspicions,
      mergeRecords: mergeRecords,
    );
  }

  @override
  Future<void> saveTree(FamilyTree tree) async {
    await _db.transaction(() async {
      await _deleteTreeRows(tree.id.value);
      await _insertTree(tree);
    });
  }

  @override
  Future<void> saveTreesAtomically(List<FamilyTree> trees) async {
    await _db.transaction(() async {
      for (final FamilyTree tree in trees) {
        await _deleteTreeRows(tree.id.value);
      }
      for (final FamilyTree tree in trees) {
        await _insertTree(tree);
      }
    });
  }

  Future<void> _deleteTreeRows(String treeId) async {
    await (_db.delete(
      _db.mergeRecords,
    )..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(
      _db.duplicateSuspicions,
    )..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(
      _db.breastfeedingLinks,
    )..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(_db.claims)..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(_db.unions)..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(
      _db.parentLinks,
    )..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(_db.people)..where((t) => t.treeId.equals(treeId))).go();
    await (_db.delete(_db.trees)..where((t) => t.id.equals(treeId))).go();
  }

  Future<void> _insertTree(FamilyTree tree) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.trees)
        .insert(
          db.TreesCompanion.insert(
            id: tree.id.value,
            name: Value(tree.name),
            ownerId: Value(tree.ownerId?.value),
            createdAt: now,
            updatedAt: now,
          ),
        );

    for (final Person person in tree.people) {
      await _db
          .into(_db.people)
          .insert(_personToCompanion(tree.id.value, person));
    }
    for (final ParentLink link in tree.parentLinks) {
      await _db
          .into(_db.parentLinks)
          .insert(
            db.ParentLinksCompanion.insert(
              treeId: tree.id.value,
              parentId: link.parentId.value,
              childId: link.childId.value,
              role: link.role.name,
              type: link.type.name,
              status: link.status.name,
            ),
          );
    }
    for (final UnionPeriod union in tree.unions) {
      await _db
          .into(_db.unions)
          .insert(_unionToCompanion(tree.id.value, union));
    }
    for (final BreastfeedingLink link in tree.breastfeedingLinks) {
      await _db
          .into(_db.breastfeedingLinks)
          .insert(
            db.BreastfeedingLinksCompanion.insert(
              treeId: tree.id.value,
              childId: link.childId.value,
              wetNurseId: link.wetNurseId.value,
              wetNurseHusbandId: Value(link.wetNurseHusbandId?.value),
            ),
          );
    }
    for (final RelationClaim claim in tree.claims) {
      await _db
          .into(_db.claims)
          .insert(
            db.ClaimsCompanion.insert(
              treeId: tree.id.value,
              id: claim.id.value,
              subjectId: claim.subjectId.value,
              relativeId: claim.relativeId.value,
              relation: claim.relation.name,
              source: claim.source.name,
              status: claim.status.name,
            ),
          );
    }
    for (final DuplicateSuspicion suspicion in tree.duplicateSuspicions) {
      await _db
          .into(_db.duplicateSuspicions)
          .insert(
            db.DuplicateSuspicionsCompanion.insert(
              treeId: tree.id.value,
              id: suspicion.id.value,
              firstPersonId: suspicion.firstPersonId.value,
              secondPersonId: suspicion.secondPersonId.value,
              source: suspicion.source.name,
            ),
          );
    }
    const BackupSerializer serializer = BackupSerializer();
    for (int seq = 0; seq < tree.mergeRecords.length; seq++) {
      final MergeRecord record = tree.mergeRecords[seq];
      await _db
          .into(_db.mergeRecords)
          .insert(
            db.MergeRecordsCompanion.insert(
              treeId: tree.id.value,
              seq: seq,
              keptPersonId: record.keptPersonId.value,
              duplicatePersonId: record.duplicatePersonId.value,
              payload: serializer.encodeMergeRecordPayload(record),
            ),
          );
    }
  }

  @override
  Future<List<FamilyTreeId>> listTreeIds() async {
    final List<db.Tree> rows = await _db.select(_db.trees).get();
    return rows.map((r) => FamilyTreeId(r.id)).toList();
  }

  @override
  Future<void> deleteTree(FamilyTreeId id) async {
    await _db.transaction(() async {
      await (_db.delete(
        _db.mergeRecords,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.duplicateSuspicions,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.breastfeedingLinks,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.claims,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.unions,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.parentLinks,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(
        _db.people,
      )..where((t) => t.treeId.equals(id.value))).go();
      await (_db.delete(_db.trees)..where((t) => t.id.equals(id.value))).go();
    });
  }

  // ---------- conversion helpers ----------

  db.PeopleCompanion _personToCompanion(String treeId, Person person) {
    return db.PeopleCompanion.insert(
      treeId: treeId,
      id: person.id.value,
      displayName: person.displayName,
      sex: Value(
        person.sex == null ? null : (person.sex == PersonSex.male ? 'M' : 'F'),
      ),
      lifeStatus: Value(person.lifeStatus.name),
      birthYear: Value(person.birthDate?.year),
      birthMonth: Value(person.birthDate?.month),
      birthDay: Value(person.birthDate?.day),
      birthCalendar: Value(person.birthDate?.calendar.name),
      birthRaw: Value(person.birthDate?.rawValue),
      birthIsApproximate: Value(person.birthDate?.isApproximate ?? false),
      deathYear: Value(person.deathDate?.year),
      deathMonth: Value(person.deathDate?.month),
      deathDay: Value(person.deathDate?.day),
      deathCalendar: Value(person.deathDate?.calendar.name),
      deathRaw: Value(person.deathDate?.rawValue),
      deathIsApproximate: Value(person.deathDate?.isApproximate ?? false),
      birthPlace: Value(person.birthPlace),
      deathPlace: Value(person.deathPlace),
      occupation: Value(person.occupation),
      education: Value(person.education),
      residence: Value(person.residence),
      bio: Value(person.bio),
      notes: Value(person.notes),
      photoRef: Value(person.photoRef),
    );
  }

  Person _personFromRow(db.PeopleData row) {
    return Person(
      id: PersonId(row.id),
      displayName: row.displayName,
      sex: row.sex == null
          ? null
          : (row.sex == 'M' ? PersonSex.male : PersonSex.female),
      lifeStatus: row.lifeStatus == null
          ? PersonLifeStatus.unknown
          : PersonLifeStatus.values.firstWhere((e) => e.name == row.lifeStatus),
      birthDate: _partialDateFromColumns(
        row.birthYear,
        row.birthMonth,
        row.birthDay,
        row.birthCalendar,
        row.birthRaw,
        row.birthIsApproximate,
      ),
      deathDate: _partialDateFromColumns(
        row.deathYear,
        row.deathMonth,
        row.deathDay,
        row.deathCalendar,
        row.deathRaw,
        row.deathIsApproximate,
      ),
      birthPlace: row.birthPlace,
      deathPlace: row.deathPlace,
      occupation: row.occupation,
      education: row.education,
      residence: row.residence,
      bio: row.bio,
      notes: row.notes,
      photoRef: row.photoRef,
    );
  }

  PartialDate? _partialDateFromColumns(
    int? year,
    int? month,
    int? day,
    String? calendar,
    String? raw,
    bool isApproximate,
  ) {
    if (year == null) {
      return null;
    }
    final CalendarSystem cal = calendar == 'hijri'
        ? CalendarSystem.hijri
        : CalendarSystem.gregorian;
    if (day != null && month != null) {
      return PartialDate.day(
        year,
        month,
        day,
        calendar: cal,
        isApproximate: isApproximate,
        rawValue: raw,
      );
    }
    if (month != null) {
      return PartialDate.month(
        year,
        month,
        calendar: cal,
        isApproximate: isApproximate,
        rawValue: raw,
      );
    }
    return PartialDate.year(
      year,
      calendar: cal,
      isApproximate: isApproximate,
      rawValue: raw,
    );
  }

  ParentLink _linkFromRow(db.ParentLink row) {
    return ParentLink(
      parentId: PersonId(row.parentId),
      childId: PersonId(row.childId),
      role: ParentRole.values.firstWhere((e) => e.name == row.role),
      type: ParentLinkType.values.firstWhere((e) => e.name == row.type),
      status: ParentLinkStatus.values.firstWhere((e) => e.name == row.status),
    );
  }

  UnionPeriod _unionFromRow(db.Union row) {
    return UnionPeriod(
      id: UnionId(row.id),
      personAId: PersonId(row.personAId),
      personBId: PersonId(row.personBId),
      state: _unionStateFromStorage(row.state),
      consummation: _consummationFromStorage(row.consummation),
      acknowledgedClaimIds: _claimIdsFromStorage(row.acknowledgedClaimIds),
      start: _partialDateFromColumns(
        row.startYear,
        row.startMonth,
        row.startDay,
        row.startCalendar,
        row.startRaw,
        false,
      ),
      end: _partialDateFromColumns(
        row.endYear,
        row.endMonth,
        row.endDay,
        row.endCalendar,
        row.endRaw,
        false,
      ),
    );
  }

  db.UnionsCompanion _unionToCompanion(String treeId, UnionPeriod union) {
    return db.UnionsCompanion.insert(
      treeId: treeId,
      id: union.id.value,
      personAId: union.personAId.value,
      personBId: union.personBId.value,
      state: union.state.name,
      consummation: Value(union.consummation.name),
      acknowledgedClaimIds: Value(
        jsonEncode(
          union.acknowledgedClaimIds
              .map((ClaimId id) => id.value)
              .toList(growable: false),
        ),
      ),
      startYear: Value(union.start?.year),
      startMonth: Value(union.start?.month),
      startDay: Value(union.start?.day),
      startCalendar: Value(union.start?.calendar.name),
      startRaw: Value(union.start?.rawValue),
      endYear: Value(union.end?.year),
      endMonth: Value(union.end?.month),
      endDay: Value(union.end?.day),
      endCalendar: Value(union.end?.calendar.name),
      endRaw: Value(union.end?.rawValue),
    );
  }

  RelationClaim _claimFromRow(db.Claim row) {
    return RelationClaim(
      id: ClaimId(row.id),
      subjectId: PersonId(row.subjectId),
      relativeId: PersonId(row.relativeId),
      relation: ClaimRelation.values.firstWhere((e) => e.name == row.relation),
      source: ClaimSource.values.firstWhere((e) => e.name == row.source),
      status: ClaimStatus.values.firstWhere((e) => e.name == row.status),
    );
  }

  DuplicateSuspicion _suspicionFromRow(db.DuplicateSuspicion row) {
    return DuplicateSuspicion(
      id: SuspicionId(row.id),
      firstPersonId: PersonId(row.firstPersonId),
      secondPersonId: PersonId(row.secondPersonId),
      source: SuspicionSource.values.firstWhere((e) => e.name == row.source),
    );
  }

  static ConsummationStatus _consummationFromStorage(String? value) {
    return ConsummationStatus.values.firstWhere(
      (ConsummationStatus status) => status.name == value,
      orElse: () => ConsummationStatus.unknown,
    );
  }

  static List<ClaimId> _claimIdsFromStorage(String? value) {
    if (value == null || value.trim().isEmpty) {
      return const <ClaimId>[];
    }
    try {
      final Object? decoded = jsonDecode(value);
      if (decoded is! List<dynamic>) {
        return const <ClaimId>[];
      }
      return decoded
          .whereType<String>()
          .where((String id) => id.trim().isNotEmpty)
          .map(ClaimId.new)
          .toList(growable: false);
    } catch (_) {
      return const <ClaimId>[];
    }
  }

  static UnionState _unionStateFromStorage(String value) {
    switch (value) {
      case 'contracted':
        return UnionState.contracted;
      case 'current':
        return UnionState.current;
      case 'divorced':
        return UnionState.revocablyDivorced;
      case 'revocablyDivorced':
        return UnionState.revocablyDivorced;
      case 'irrevocablyDivorced':
        return UnionState.irrevocablyDivorced;
      case 'ended':
        return UnionState.irrevocablyDivorced;
      case 'waitingPeriod':
        return UnionState.waitingPeriod;
      case 'widowed':
        return UnionState.widowed;
      case 'unknown':
        return UnionState.unknown;
      default:
        return UnionState.values.firstWhere(
          (e) => e.name == value,
          orElse: () => UnionState.unknown,
        );
    }
  }
}

// Person constructor requires fields; let me check Person signature.
