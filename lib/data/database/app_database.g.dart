// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $TreesTable extends Trees with TableInfo<$TreesTable, Tree> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TreesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    ownerId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trees';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tree> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Tree map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tree(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TreesTable createAlias(String alias) {
    return $TreesTable(attachedDatabase, alias);
  }
}

class Tree extends DataClass implements Insertable<Tree> {
  final String id;
  final String? name;
  final String? ownerId;
  final int createdAt;
  final int updatedAt;
  const Tree({
    required this.id,
    this.name,
    this.ownerId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TreesCompanion toCompanion(bool nullToAbsent) {
    return TreesCompanion(
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      ownerId: ownerId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Tree.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tree(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String?>(name),
      'ownerId': serializer.toJson<String?>(ownerId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Tree copyWith({
    String? id,
    Value<String?> name = const Value.absent(),
    Value<String?> ownerId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Tree(
    id: id ?? this.id,
    name: name.present ? name.value : this.name,
    ownerId: ownerId.present ? ownerId.value : this.ownerId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Tree copyWithCompanion(TreesCompanion data) {
    return Tree(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tree(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ownerId: $ownerId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, ownerId, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tree &&
          other.id == this.id &&
          other.name == this.name &&
          other.ownerId == this.ownerId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TreesCompanion extends UpdateCompanion<Tree> {
  final Value<String> id;
  final Value<String?> name;
  final Value<String?> ownerId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TreesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TreesCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.ownerId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Tree> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? ownerId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (ownerId != null) 'owner_id': ownerId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TreesCompanion copyWith({
    Value<String>? id,
    Value<String?>? name,
    Value<String?>? ownerId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TreesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TreesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ownerId: $ownerId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, PeopleData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lifeStatusMeta = const VerificationMeta(
    'lifeStatus',
  );
  @override
  late final GeneratedColumn<String> lifeStatus = GeneratedColumn<String>(
    'life_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthYearMeta = const VerificationMeta(
    'birthYear',
  );
  @override
  late final GeneratedColumn<int> birthYear = GeneratedColumn<int>(
    'birth_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthMonthMeta = const VerificationMeta(
    'birthMonth',
  );
  @override
  late final GeneratedColumn<int> birthMonth = GeneratedColumn<int>(
    'birth_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthDayMeta = const VerificationMeta(
    'birthDay',
  );
  @override
  late final GeneratedColumn<int> birthDay = GeneratedColumn<int>(
    'birth_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthCalendarMeta = const VerificationMeta(
    'birthCalendar',
  );
  @override
  late final GeneratedColumn<String> birthCalendar = GeneratedColumn<String>(
    'birth_calendar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthRawMeta = const VerificationMeta(
    'birthRaw',
  );
  @override
  late final GeneratedColumn<String> birthRaw = GeneratedColumn<String>(
    'birth_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthIsApproximateMeta =
      const VerificationMeta('birthIsApproximate');
  @override
  late final GeneratedColumn<bool> birthIsApproximate = GeneratedColumn<bool>(
    'birth_is_approximate',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("birth_is_approximate" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deathYearMeta = const VerificationMeta(
    'deathYear',
  );
  @override
  late final GeneratedColumn<int> deathYear = GeneratedColumn<int>(
    'death_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathMonthMeta = const VerificationMeta(
    'deathMonth',
  );
  @override
  late final GeneratedColumn<int> deathMonth = GeneratedColumn<int>(
    'death_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathDayMeta = const VerificationMeta(
    'deathDay',
  );
  @override
  late final GeneratedColumn<int> deathDay = GeneratedColumn<int>(
    'death_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathCalendarMeta = const VerificationMeta(
    'deathCalendar',
  );
  @override
  late final GeneratedColumn<String> deathCalendar = GeneratedColumn<String>(
    'death_calendar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathRawMeta = const VerificationMeta(
    'deathRaw',
  );
  @override
  late final GeneratedColumn<String> deathRaw = GeneratedColumn<String>(
    'death_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathIsApproximateMeta =
      const VerificationMeta('deathIsApproximate');
  @override
  late final GeneratedColumn<bool> deathIsApproximate = GeneratedColumn<bool>(
    'death_is_approximate',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("death_is_approximate" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _birthPlaceMeta = const VerificationMeta(
    'birthPlace',
  );
  @override
  late final GeneratedColumn<String> birthPlace = GeneratedColumn<String>(
    'birth_place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deathPlaceMeta = const VerificationMeta(
    'deathPlace',
  );
  @override
  late final GeneratedColumn<String> deathPlace = GeneratedColumn<String>(
    'death_place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occupationMeta = const VerificationMeta(
    'occupation',
  );
  @override
  late final GeneratedColumn<String> occupation = GeneratedColumn<String>(
    'occupation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _educationMeta = const VerificationMeta(
    'education',
  );
  @override
  late final GeneratedColumn<String> education = GeneratedColumn<String>(
    'education',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _residenceMeta = const VerificationMeta(
    'residence',
  );
  @override
  late final GeneratedColumn<String> residence = GeneratedColumn<String>(
    'residence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
    'bio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoRefMeta = const VerificationMeta(
    'photoRef',
  );
  @override
  late final GeneratedColumn<String> photoRef = GeneratedColumn<String>(
    'photo_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    id,
    displayName,
    sex,
    lifeStatus,
    birthYear,
    birthMonth,
    birthDay,
    birthCalendar,
    birthRaw,
    birthIsApproximate,
    deathYear,
    deathMonth,
    deathDay,
    deathCalendar,
    deathRaw,
    deathIsApproximate,
    birthPlace,
    deathPlace,
    occupation,
    education,
    residence,
    bio,
    notes,
    photoRef,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeopleData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    }
    if (data.containsKey('life_status')) {
      context.handle(
        _lifeStatusMeta,
        lifeStatus.isAcceptableOrUnknown(data['life_status']!, _lifeStatusMeta),
      );
    }
    if (data.containsKey('birth_year')) {
      context.handle(
        _birthYearMeta,
        birthYear.isAcceptableOrUnknown(data['birth_year']!, _birthYearMeta),
      );
    }
    if (data.containsKey('birth_month')) {
      context.handle(
        _birthMonthMeta,
        birthMonth.isAcceptableOrUnknown(data['birth_month']!, _birthMonthMeta),
      );
    }
    if (data.containsKey('birth_day')) {
      context.handle(
        _birthDayMeta,
        birthDay.isAcceptableOrUnknown(data['birth_day']!, _birthDayMeta),
      );
    }
    if (data.containsKey('birth_calendar')) {
      context.handle(
        _birthCalendarMeta,
        birthCalendar.isAcceptableOrUnknown(
          data['birth_calendar']!,
          _birthCalendarMeta,
        ),
      );
    }
    if (data.containsKey('birth_raw')) {
      context.handle(
        _birthRawMeta,
        birthRaw.isAcceptableOrUnknown(data['birth_raw']!, _birthRawMeta),
      );
    }
    if (data.containsKey('birth_is_approximate')) {
      context.handle(
        _birthIsApproximateMeta,
        birthIsApproximate.isAcceptableOrUnknown(
          data['birth_is_approximate']!,
          _birthIsApproximateMeta,
        ),
      );
    }
    if (data.containsKey('death_year')) {
      context.handle(
        _deathYearMeta,
        deathYear.isAcceptableOrUnknown(data['death_year']!, _deathYearMeta),
      );
    }
    if (data.containsKey('death_month')) {
      context.handle(
        _deathMonthMeta,
        deathMonth.isAcceptableOrUnknown(data['death_month']!, _deathMonthMeta),
      );
    }
    if (data.containsKey('death_day')) {
      context.handle(
        _deathDayMeta,
        deathDay.isAcceptableOrUnknown(data['death_day']!, _deathDayMeta),
      );
    }
    if (data.containsKey('death_calendar')) {
      context.handle(
        _deathCalendarMeta,
        deathCalendar.isAcceptableOrUnknown(
          data['death_calendar']!,
          _deathCalendarMeta,
        ),
      );
    }
    if (data.containsKey('death_raw')) {
      context.handle(
        _deathRawMeta,
        deathRaw.isAcceptableOrUnknown(data['death_raw']!, _deathRawMeta),
      );
    }
    if (data.containsKey('death_is_approximate')) {
      context.handle(
        _deathIsApproximateMeta,
        deathIsApproximate.isAcceptableOrUnknown(
          data['death_is_approximate']!,
          _deathIsApproximateMeta,
        ),
      );
    }
    if (data.containsKey('birth_place')) {
      context.handle(
        _birthPlaceMeta,
        birthPlace.isAcceptableOrUnknown(data['birth_place']!, _birthPlaceMeta),
      );
    }
    if (data.containsKey('death_place')) {
      context.handle(
        _deathPlaceMeta,
        deathPlace.isAcceptableOrUnknown(data['death_place']!, _deathPlaceMeta),
      );
    }
    if (data.containsKey('occupation')) {
      context.handle(
        _occupationMeta,
        occupation.isAcceptableOrUnknown(data['occupation']!, _occupationMeta),
      );
    }
    if (data.containsKey('education')) {
      context.handle(
        _educationMeta,
        education.isAcceptableOrUnknown(data['education']!, _educationMeta),
      );
    }
    if (data.containsKey('residence')) {
      context.handle(
        _residenceMeta,
        residence.isAcceptableOrUnknown(data['residence']!, _residenceMeta),
      );
    }
    if (data.containsKey('bio')) {
      context.handle(
        _bioMeta,
        bio.isAcceptableOrUnknown(data['bio']!, _bioMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('photo_ref')) {
      context.handle(
        _photoRefMeta,
        photoRef.isAcceptableOrUnknown(data['photo_ref']!, _photoRefMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, id};
  @override
  PeopleData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeopleData(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      ),
      lifeStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}life_status'],
      ),
      birthYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birth_year'],
      ),
      birthMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birth_month'],
      ),
      birthDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birth_day'],
      ),
      birthCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}birth_calendar'],
      ),
      birthRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}birth_raw'],
      ),
      birthIsApproximate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}birth_is_approximate'],
      )!,
      deathYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}death_year'],
      ),
      deathMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}death_month'],
      ),
      deathDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}death_day'],
      ),
      deathCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}death_calendar'],
      ),
      deathRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}death_raw'],
      ),
      deathIsApproximate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}death_is_approximate'],
      )!,
      birthPlace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}birth_place'],
      ),
      deathPlace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}death_place'],
      ),
      occupation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occupation'],
      ),
      education: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}education'],
      ),
      residence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}residence'],
      ),
      bio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      photoRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_ref'],
      ),
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PeopleData extends DataClass implements Insertable<PeopleData> {
  final String treeId;
  final String id;
  final String displayName;

  /// 'M' or 'F' or null when unknown. Never inferred from the name.
  final String? sex;
  final String? lifeStatus;
  final int? birthYear;
  final int? birthMonth;
  final int? birthDay;
  final String? birthCalendar;
  final String? birthRaw;
  final bool birthIsApproximate;
  final int? deathYear;
  final int? deathMonth;
  final int? deathDay;
  final String? deathCalendar;
  final String? deathRaw;
  final bool deathIsApproximate;
  final String? birthPlace;
  final String? deathPlace;
  final String? occupation;
  final String? education;
  final String? residence;
  final String? bio;
  final String? notes;
  final String? photoRef;
  const PeopleData({
    required this.treeId,
    required this.id,
    required this.displayName,
    this.sex,
    this.lifeStatus,
    this.birthYear,
    this.birthMonth,
    this.birthDay,
    this.birthCalendar,
    this.birthRaw,
    required this.birthIsApproximate,
    this.deathYear,
    this.deathMonth,
    this.deathDay,
    this.deathCalendar,
    this.deathRaw,
    required this.deathIsApproximate,
    this.birthPlace,
    this.deathPlace,
    this.occupation,
    this.education,
    this.residence,
    this.bio,
    this.notes,
    this.photoRef,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || sex != null) {
      map['sex'] = Variable<String>(sex);
    }
    if (!nullToAbsent || lifeStatus != null) {
      map['life_status'] = Variable<String>(lifeStatus);
    }
    if (!nullToAbsent || birthYear != null) {
      map['birth_year'] = Variable<int>(birthYear);
    }
    if (!nullToAbsent || birthMonth != null) {
      map['birth_month'] = Variable<int>(birthMonth);
    }
    if (!nullToAbsent || birthDay != null) {
      map['birth_day'] = Variable<int>(birthDay);
    }
    if (!nullToAbsent || birthCalendar != null) {
      map['birth_calendar'] = Variable<String>(birthCalendar);
    }
    if (!nullToAbsent || birthRaw != null) {
      map['birth_raw'] = Variable<String>(birthRaw);
    }
    map['birth_is_approximate'] = Variable<bool>(birthIsApproximate);
    if (!nullToAbsent || deathYear != null) {
      map['death_year'] = Variable<int>(deathYear);
    }
    if (!nullToAbsent || deathMonth != null) {
      map['death_month'] = Variable<int>(deathMonth);
    }
    if (!nullToAbsent || deathDay != null) {
      map['death_day'] = Variable<int>(deathDay);
    }
    if (!nullToAbsent || deathCalendar != null) {
      map['death_calendar'] = Variable<String>(deathCalendar);
    }
    if (!nullToAbsent || deathRaw != null) {
      map['death_raw'] = Variable<String>(deathRaw);
    }
    map['death_is_approximate'] = Variable<bool>(deathIsApproximate);
    if (!nullToAbsent || birthPlace != null) {
      map['birth_place'] = Variable<String>(birthPlace);
    }
    if (!nullToAbsent || deathPlace != null) {
      map['death_place'] = Variable<String>(deathPlace);
    }
    if (!nullToAbsent || occupation != null) {
      map['occupation'] = Variable<String>(occupation);
    }
    if (!nullToAbsent || education != null) {
      map['education'] = Variable<String>(education);
    }
    if (!nullToAbsent || residence != null) {
      map['residence'] = Variable<String>(residence);
    }
    if (!nullToAbsent || bio != null) {
      map['bio'] = Variable<String>(bio);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || photoRef != null) {
      map['photo_ref'] = Variable<String>(photoRef);
    }
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      treeId: Value(treeId),
      id: Value(id),
      displayName: Value(displayName),
      sex: sex == null && nullToAbsent ? const Value.absent() : Value(sex),
      lifeStatus: lifeStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(lifeStatus),
      birthYear: birthYear == null && nullToAbsent
          ? const Value.absent()
          : Value(birthYear),
      birthMonth: birthMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(birthMonth),
      birthDay: birthDay == null && nullToAbsent
          ? const Value.absent()
          : Value(birthDay),
      birthCalendar: birthCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(birthCalendar),
      birthRaw: birthRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(birthRaw),
      birthIsApproximate: Value(birthIsApproximate),
      deathYear: deathYear == null && nullToAbsent
          ? const Value.absent()
          : Value(deathYear),
      deathMonth: deathMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(deathMonth),
      deathDay: deathDay == null && nullToAbsent
          ? const Value.absent()
          : Value(deathDay),
      deathCalendar: deathCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(deathCalendar),
      deathRaw: deathRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(deathRaw),
      deathIsApproximate: Value(deathIsApproximate),
      birthPlace: birthPlace == null && nullToAbsent
          ? const Value.absent()
          : Value(birthPlace),
      deathPlace: deathPlace == null && nullToAbsent
          ? const Value.absent()
          : Value(deathPlace),
      occupation: occupation == null && nullToAbsent
          ? const Value.absent()
          : Value(occupation),
      education: education == null && nullToAbsent
          ? const Value.absent()
          : Value(education),
      residence: residence == null && nullToAbsent
          ? const Value.absent()
          : Value(residence),
      bio: bio == null && nullToAbsent ? const Value.absent() : Value(bio),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      photoRef: photoRef == null && nullToAbsent
          ? const Value.absent()
          : Value(photoRef),
    );
  }

  factory PeopleData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeopleData(
      treeId: serializer.fromJson<String>(json['treeId']),
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      sex: serializer.fromJson<String?>(json['sex']),
      lifeStatus: serializer.fromJson<String?>(json['lifeStatus']),
      birthYear: serializer.fromJson<int?>(json['birthYear']),
      birthMonth: serializer.fromJson<int?>(json['birthMonth']),
      birthDay: serializer.fromJson<int?>(json['birthDay']),
      birthCalendar: serializer.fromJson<String?>(json['birthCalendar']),
      birthRaw: serializer.fromJson<String?>(json['birthRaw']),
      birthIsApproximate: serializer.fromJson<bool>(json['birthIsApproximate']),
      deathYear: serializer.fromJson<int?>(json['deathYear']),
      deathMonth: serializer.fromJson<int?>(json['deathMonth']),
      deathDay: serializer.fromJson<int?>(json['deathDay']),
      deathCalendar: serializer.fromJson<String?>(json['deathCalendar']),
      deathRaw: serializer.fromJson<String?>(json['deathRaw']),
      deathIsApproximate: serializer.fromJson<bool>(json['deathIsApproximate']),
      birthPlace: serializer.fromJson<String?>(json['birthPlace']),
      deathPlace: serializer.fromJson<String?>(json['deathPlace']),
      occupation: serializer.fromJson<String?>(json['occupation']),
      education: serializer.fromJson<String?>(json['education']),
      residence: serializer.fromJson<String?>(json['residence']),
      bio: serializer.fromJson<String?>(json['bio']),
      notes: serializer.fromJson<String?>(json['notes']),
      photoRef: serializer.fromJson<String?>(json['photoRef']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'sex': serializer.toJson<String?>(sex),
      'lifeStatus': serializer.toJson<String?>(lifeStatus),
      'birthYear': serializer.toJson<int?>(birthYear),
      'birthMonth': serializer.toJson<int?>(birthMonth),
      'birthDay': serializer.toJson<int?>(birthDay),
      'birthCalendar': serializer.toJson<String?>(birthCalendar),
      'birthRaw': serializer.toJson<String?>(birthRaw),
      'birthIsApproximate': serializer.toJson<bool>(birthIsApproximate),
      'deathYear': serializer.toJson<int?>(deathYear),
      'deathMonth': serializer.toJson<int?>(deathMonth),
      'deathDay': serializer.toJson<int?>(deathDay),
      'deathCalendar': serializer.toJson<String?>(deathCalendar),
      'deathRaw': serializer.toJson<String?>(deathRaw),
      'deathIsApproximate': serializer.toJson<bool>(deathIsApproximate),
      'birthPlace': serializer.toJson<String?>(birthPlace),
      'deathPlace': serializer.toJson<String?>(deathPlace),
      'occupation': serializer.toJson<String?>(occupation),
      'education': serializer.toJson<String?>(education),
      'residence': serializer.toJson<String?>(residence),
      'bio': serializer.toJson<String?>(bio),
      'notes': serializer.toJson<String?>(notes),
      'photoRef': serializer.toJson<String?>(photoRef),
    };
  }

  PeopleData copyWith({
    String? treeId,
    String? id,
    String? displayName,
    Value<String?> sex = const Value.absent(),
    Value<String?> lifeStatus = const Value.absent(),
    Value<int?> birthYear = const Value.absent(),
    Value<int?> birthMonth = const Value.absent(),
    Value<int?> birthDay = const Value.absent(),
    Value<String?> birthCalendar = const Value.absent(),
    Value<String?> birthRaw = const Value.absent(),
    bool? birthIsApproximate,
    Value<int?> deathYear = const Value.absent(),
    Value<int?> deathMonth = const Value.absent(),
    Value<int?> deathDay = const Value.absent(),
    Value<String?> deathCalendar = const Value.absent(),
    Value<String?> deathRaw = const Value.absent(),
    bool? deathIsApproximate,
    Value<String?> birthPlace = const Value.absent(),
    Value<String?> deathPlace = const Value.absent(),
    Value<String?> occupation = const Value.absent(),
    Value<String?> education = const Value.absent(),
    Value<String?> residence = const Value.absent(),
    Value<String?> bio = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> photoRef = const Value.absent(),
  }) => PeopleData(
    treeId: treeId ?? this.treeId,
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    sex: sex.present ? sex.value : this.sex,
    lifeStatus: lifeStatus.present ? lifeStatus.value : this.lifeStatus,
    birthYear: birthYear.present ? birthYear.value : this.birthYear,
    birthMonth: birthMonth.present ? birthMonth.value : this.birthMonth,
    birthDay: birthDay.present ? birthDay.value : this.birthDay,
    birthCalendar: birthCalendar.present
        ? birthCalendar.value
        : this.birthCalendar,
    birthRaw: birthRaw.present ? birthRaw.value : this.birthRaw,
    birthIsApproximate: birthIsApproximate ?? this.birthIsApproximate,
    deathYear: deathYear.present ? deathYear.value : this.deathYear,
    deathMonth: deathMonth.present ? deathMonth.value : this.deathMonth,
    deathDay: deathDay.present ? deathDay.value : this.deathDay,
    deathCalendar: deathCalendar.present
        ? deathCalendar.value
        : this.deathCalendar,
    deathRaw: deathRaw.present ? deathRaw.value : this.deathRaw,
    deathIsApproximate: deathIsApproximate ?? this.deathIsApproximate,
    birthPlace: birthPlace.present ? birthPlace.value : this.birthPlace,
    deathPlace: deathPlace.present ? deathPlace.value : this.deathPlace,
    occupation: occupation.present ? occupation.value : this.occupation,
    education: education.present ? education.value : this.education,
    residence: residence.present ? residence.value : this.residence,
    bio: bio.present ? bio.value : this.bio,
    notes: notes.present ? notes.value : this.notes,
    photoRef: photoRef.present ? photoRef.value : this.photoRef,
  );
  PeopleData copyWithCompanion(PeopleCompanion data) {
    return PeopleData(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      sex: data.sex.present ? data.sex.value : this.sex,
      lifeStatus: data.lifeStatus.present
          ? data.lifeStatus.value
          : this.lifeStatus,
      birthYear: data.birthYear.present ? data.birthYear.value : this.birthYear,
      birthMonth: data.birthMonth.present
          ? data.birthMonth.value
          : this.birthMonth,
      birthDay: data.birthDay.present ? data.birthDay.value : this.birthDay,
      birthCalendar: data.birthCalendar.present
          ? data.birthCalendar.value
          : this.birthCalendar,
      birthRaw: data.birthRaw.present ? data.birthRaw.value : this.birthRaw,
      birthIsApproximate: data.birthIsApproximate.present
          ? data.birthIsApproximate.value
          : this.birthIsApproximate,
      deathYear: data.deathYear.present ? data.deathYear.value : this.deathYear,
      deathMonth: data.deathMonth.present
          ? data.deathMonth.value
          : this.deathMonth,
      deathDay: data.deathDay.present ? data.deathDay.value : this.deathDay,
      deathCalendar: data.deathCalendar.present
          ? data.deathCalendar.value
          : this.deathCalendar,
      deathRaw: data.deathRaw.present ? data.deathRaw.value : this.deathRaw,
      deathIsApproximate: data.deathIsApproximate.present
          ? data.deathIsApproximate.value
          : this.deathIsApproximate,
      birthPlace: data.birthPlace.present
          ? data.birthPlace.value
          : this.birthPlace,
      deathPlace: data.deathPlace.present
          ? data.deathPlace.value
          : this.deathPlace,
      occupation: data.occupation.present
          ? data.occupation.value
          : this.occupation,
      education: data.education.present ? data.education.value : this.education,
      residence: data.residence.present ? data.residence.value : this.residence,
      bio: data.bio.present ? data.bio.value : this.bio,
      notes: data.notes.present ? data.notes.value : this.notes,
      photoRef: data.photoRef.present ? data.photoRef.value : this.photoRef,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeopleData(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('sex: $sex, ')
          ..write('lifeStatus: $lifeStatus, ')
          ..write('birthYear: $birthYear, ')
          ..write('birthMonth: $birthMonth, ')
          ..write('birthDay: $birthDay, ')
          ..write('birthCalendar: $birthCalendar, ')
          ..write('birthRaw: $birthRaw, ')
          ..write('birthIsApproximate: $birthIsApproximate, ')
          ..write('deathYear: $deathYear, ')
          ..write('deathMonth: $deathMonth, ')
          ..write('deathDay: $deathDay, ')
          ..write('deathCalendar: $deathCalendar, ')
          ..write('deathRaw: $deathRaw, ')
          ..write('deathIsApproximate: $deathIsApproximate, ')
          ..write('birthPlace: $birthPlace, ')
          ..write('deathPlace: $deathPlace, ')
          ..write('occupation: $occupation, ')
          ..write('education: $education, ')
          ..write('residence: $residence, ')
          ..write('bio: $bio, ')
          ..write('notes: $notes, ')
          ..write('photoRef: $photoRef')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    treeId,
    id,
    displayName,
    sex,
    lifeStatus,
    birthYear,
    birthMonth,
    birthDay,
    birthCalendar,
    birthRaw,
    birthIsApproximate,
    deathYear,
    deathMonth,
    deathDay,
    deathCalendar,
    deathRaw,
    deathIsApproximate,
    birthPlace,
    deathPlace,
    occupation,
    education,
    residence,
    bio,
    notes,
    photoRef,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeopleData &&
          other.treeId == this.treeId &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.sex == this.sex &&
          other.lifeStatus == this.lifeStatus &&
          other.birthYear == this.birthYear &&
          other.birthMonth == this.birthMonth &&
          other.birthDay == this.birthDay &&
          other.birthCalendar == this.birthCalendar &&
          other.birthRaw == this.birthRaw &&
          other.birthIsApproximate == this.birthIsApproximate &&
          other.deathYear == this.deathYear &&
          other.deathMonth == this.deathMonth &&
          other.deathDay == this.deathDay &&
          other.deathCalendar == this.deathCalendar &&
          other.deathRaw == this.deathRaw &&
          other.deathIsApproximate == this.deathIsApproximate &&
          other.birthPlace == this.birthPlace &&
          other.deathPlace == this.deathPlace &&
          other.occupation == this.occupation &&
          other.education == this.education &&
          other.residence == this.residence &&
          other.bio == this.bio &&
          other.notes == this.notes &&
          other.photoRef == this.photoRef);
}

class PeopleCompanion extends UpdateCompanion<PeopleData> {
  final Value<String> treeId;
  final Value<String> id;
  final Value<String> displayName;
  final Value<String?> sex;
  final Value<String?> lifeStatus;
  final Value<int?> birthYear;
  final Value<int?> birthMonth;
  final Value<int?> birthDay;
  final Value<String?> birthCalendar;
  final Value<String?> birthRaw;
  final Value<bool> birthIsApproximate;
  final Value<int?> deathYear;
  final Value<int?> deathMonth;
  final Value<int?> deathDay;
  final Value<String?> deathCalendar;
  final Value<String?> deathRaw;
  final Value<bool> deathIsApproximate;
  final Value<String?> birthPlace;
  final Value<String?> deathPlace;
  final Value<String?> occupation;
  final Value<String?> education;
  final Value<String?> residence;
  final Value<String?> bio;
  final Value<String?> notes;
  final Value<String?> photoRef;
  final Value<int> rowid;
  const PeopleCompanion({
    this.treeId = const Value.absent(),
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.sex = const Value.absent(),
    this.lifeStatus = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.birthMonth = const Value.absent(),
    this.birthDay = const Value.absent(),
    this.birthCalendar = const Value.absent(),
    this.birthRaw = const Value.absent(),
    this.birthIsApproximate = const Value.absent(),
    this.deathYear = const Value.absent(),
    this.deathMonth = const Value.absent(),
    this.deathDay = const Value.absent(),
    this.deathCalendar = const Value.absent(),
    this.deathRaw = const Value.absent(),
    this.deathIsApproximate = const Value.absent(),
    this.birthPlace = const Value.absent(),
    this.deathPlace = const Value.absent(),
    this.occupation = const Value.absent(),
    this.education = const Value.absent(),
    this.residence = const Value.absent(),
    this.bio = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoRef = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String treeId,
    required String id,
    required String displayName,
    this.sex = const Value.absent(),
    this.lifeStatus = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.birthMonth = const Value.absent(),
    this.birthDay = const Value.absent(),
    this.birthCalendar = const Value.absent(),
    this.birthRaw = const Value.absent(),
    this.birthIsApproximate = const Value.absent(),
    this.deathYear = const Value.absent(),
    this.deathMonth = const Value.absent(),
    this.deathDay = const Value.absent(),
    this.deathCalendar = const Value.absent(),
    this.deathRaw = const Value.absent(),
    this.deathIsApproximate = const Value.absent(),
    this.birthPlace = const Value.absent(),
    this.deathPlace = const Value.absent(),
    this.occupation = const Value.absent(),
    this.education = const Value.absent(),
    this.residence = const Value.absent(),
    this.bio = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoRef = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       id = Value(id),
       displayName = Value(displayName);
  static Insertable<PeopleData> custom({
    Expression<String>? treeId,
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? sex,
    Expression<String>? lifeStatus,
    Expression<int>? birthYear,
    Expression<int>? birthMonth,
    Expression<int>? birthDay,
    Expression<String>? birthCalendar,
    Expression<String>? birthRaw,
    Expression<bool>? birthIsApproximate,
    Expression<int>? deathYear,
    Expression<int>? deathMonth,
    Expression<int>? deathDay,
    Expression<String>? deathCalendar,
    Expression<String>? deathRaw,
    Expression<bool>? deathIsApproximate,
    Expression<String>? birthPlace,
    Expression<String>? deathPlace,
    Expression<String>? occupation,
    Expression<String>? education,
    Expression<String>? residence,
    Expression<String>? bio,
    Expression<String>? notes,
    Expression<String>? photoRef,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (sex != null) 'sex': sex,
      if (lifeStatus != null) 'life_status': lifeStatus,
      if (birthYear != null) 'birth_year': birthYear,
      if (birthMonth != null) 'birth_month': birthMonth,
      if (birthDay != null) 'birth_day': birthDay,
      if (birthCalendar != null) 'birth_calendar': birthCalendar,
      if (birthRaw != null) 'birth_raw': birthRaw,
      if (birthIsApproximate != null)
        'birth_is_approximate': birthIsApproximate,
      if (deathYear != null) 'death_year': deathYear,
      if (deathMonth != null) 'death_month': deathMonth,
      if (deathDay != null) 'death_day': deathDay,
      if (deathCalendar != null) 'death_calendar': deathCalendar,
      if (deathRaw != null) 'death_raw': deathRaw,
      if (deathIsApproximate != null)
        'death_is_approximate': deathIsApproximate,
      if (birthPlace != null) 'birth_place': birthPlace,
      if (deathPlace != null) 'death_place': deathPlace,
      if (occupation != null) 'occupation': occupation,
      if (education != null) 'education': education,
      if (residence != null) 'residence': residence,
      if (bio != null) 'bio': bio,
      if (notes != null) 'notes': notes,
      if (photoRef != null) 'photo_ref': photoRef,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({
    Value<String>? treeId,
    Value<String>? id,
    Value<String>? displayName,
    Value<String?>? sex,
    Value<String?>? lifeStatus,
    Value<int?>? birthYear,
    Value<int?>? birthMonth,
    Value<int?>? birthDay,
    Value<String?>? birthCalendar,
    Value<String?>? birthRaw,
    Value<bool>? birthIsApproximate,
    Value<int?>? deathYear,
    Value<int?>? deathMonth,
    Value<int?>? deathDay,
    Value<String?>? deathCalendar,
    Value<String?>? deathRaw,
    Value<bool>? deathIsApproximate,
    Value<String?>? birthPlace,
    Value<String?>? deathPlace,
    Value<String?>? occupation,
    Value<String?>? education,
    Value<String?>? residence,
    Value<String?>? bio,
    Value<String?>? notes,
    Value<String?>? photoRef,
    Value<int>? rowid,
  }) {
    return PeopleCompanion(
      treeId: treeId ?? this.treeId,
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      sex: sex ?? this.sex,
      lifeStatus: lifeStatus ?? this.lifeStatus,
      birthYear: birthYear ?? this.birthYear,
      birthMonth: birthMonth ?? this.birthMonth,
      birthDay: birthDay ?? this.birthDay,
      birthCalendar: birthCalendar ?? this.birthCalendar,
      birthRaw: birthRaw ?? this.birthRaw,
      birthIsApproximate: birthIsApproximate ?? this.birthIsApproximate,
      deathYear: deathYear ?? this.deathYear,
      deathMonth: deathMonth ?? this.deathMonth,
      deathDay: deathDay ?? this.deathDay,
      deathCalendar: deathCalendar ?? this.deathCalendar,
      deathRaw: deathRaw ?? this.deathRaw,
      deathIsApproximate: deathIsApproximate ?? this.deathIsApproximate,
      birthPlace: birthPlace ?? this.birthPlace,
      deathPlace: deathPlace ?? this.deathPlace,
      occupation: occupation ?? this.occupation,
      education: education ?? this.education,
      residence: residence ?? this.residence,
      bio: bio ?? this.bio,
      notes: notes ?? this.notes,
      photoRef: photoRef ?? this.photoRef,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (lifeStatus.present) {
      map['life_status'] = Variable<String>(lifeStatus.value);
    }
    if (birthYear.present) {
      map['birth_year'] = Variable<int>(birthYear.value);
    }
    if (birthMonth.present) {
      map['birth_month'] = Variable<int>(birthMonth.value);
    }
    if (birthDay.present) {
      map['birth_day'] = Variable<int>(birthDay.value);
    }
    if (birthCalendar.present) {
      map['birth_calendar'] = Variable<String>(birthCalendar.value);
    }
    if (birthRaw.present) {
      map['birth_raw'] = Variable<String>(birthRaw.value);
    }
    if (birthIsApproximate.present) {
      map['birth_is_approximate'] = Variable<bool>(birthIsApproximate.value);
    }
    if (deathYear.present) {
      map['death_year'] = Variable<int>(deathYear.value);
    }
    if (deathMonth.present) {
      map['death_month'] = Variable<int>(deathMonth.value);
    }
    if (deathDay.present) {
      map['death_day'] = Variable<int>(deathDay.value);
    }
    if (deathCalendar.present) {
      map['death_calendar'] = Variable<String>(deathCalendar.value);
    }
    if (deathRaw.present) {
      map['death_raw'] = Variable<String>(deathRaw.value);
    }
    if (deathIsApproximate.present) {
      map['death_is_approximate'] = Variable<bool>(deathIsApproximate.value);
    }
    if (birthPlace.present) {
      map['birth_place'] = Variable<String>(birthPlace.value);
    }
    if (deathPlace.present) {
      map['death_place'] = Variable<String>(deathPlace.value);
    }
    if (occupation.present) {
      map['occupation'] = Variable<String>(occupation.value);
    }
    if (education.present) {
      map['education'] = Variable<String>(education.value);
    }
    if (residence.present) {
      map['residence'] = Variable<String>(residence.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (photoRef.present) {
      map['photo_ref'] = Variable<String>(photoRef.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('sex: $sex, ')
          ..write('lifeStatus: $lifeStatus, ')
          ..write('birthYear: $birthYear, ')
          ..write('birthMonth: $birthMonth, ')
          ..write('birthDay: $birthDay, ')
          ..write('birthCalendar: $birthCalendar, ')
          ..write('birthRaw: $birthRaw, ')
          ..write('birthIsApproximate: $birthIsApproximate, ')
          ..write('deathYear: $deathYear, ')
          ..write('deathMonth: $deathMonth, ')
          ..write('deathDay: $deathDay, ')
          ..write('deathCalendar: $deathCalendar, ')
          ..write('deathRaw: $deathRaw, ')
          ..write('deathIsApproximate: $deathIsApproximate, ')
          ..write('birthPlace: $birthPlace, ')
          ..write('deathPlace: $deathPlace, ')
          ..write('occupation: $occupation, ')
          ..write('education: $education, ')
          ..write('residence: $residence, ')
          ..write('bio: $bio, ')
          ..write('notes: $notes, ')
          ..write('photoRef: $photoRef, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ParentLinksTable extends ParentLinks
    with TableInfo<$ParentLinksTable, ParentLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ParentLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _childIdMeta = const VerificationMeta(
    'childId',
  );
  @override
  late final GeneratedColumn<String> childId = GeneratedColumn<String>(
    'child_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    parentId,
    childId,
    role,
    type,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'parent_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<ParentLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_parentIdMeta);
    }
    if (data.containsKey('child_id')) {
      context.handle(
        _childIdMeta,
        childId.isAcceptableOrUnknown(data['child_id']!, _childIdMeta),
      );
    } else if (isInserting) {
      context.missing(_childIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, parentId, childId, role};
  @override
  ParentLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ParentLink(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      )!,
      childId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $ParentLinksTable createAlias(String alias) {
    return $ParentLinksTable(attachedDatabase, alias);
  }
}

class ParentLink extends DataClass implements Insertable<ParentLink> {
  final String treeId;
  final String parentId;
  final String childId;
  final String role;
  final String type;
  final String status;
  const ParentLink({
    required this.treeId,
    required this.parentId,
    required this.childId,
    required this.role,
    required this.type,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['parent_id'] = Variable<String>(parentId);
    map['child_id'] = Variable<String>(childId);
    map['role'] = Variable<String>(role);
    map['type'] = Variable<String>(type);
    map['status'] = Variable<String>(status);
    return map;
  }

  ParentLinksCompanion toCompanion(bool nullToAbsent) {
    return ParentLinksCompanion(
      treeId: Value(treeId),
      parentId: Value(parentId),
      childId: Value(childId),
      role: Value(role),
      type: Value(type),
      status: Value(status),
    );
  }

  factory ParentLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ParentLink(
      treeId: serializer.fromJson<String>(json['treeId']),
      parentId: serializer.fromJson<String>(json['parentId']),
      childId: serializer.fromJson<String>(json['childId']),
      role: serializer.fromJson<String>(json['role']),
      type: serializer.fromJson<String>(json['type']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'parentId': serializer.toJson<String>(parentId),
      'childId': serializer.toJson<String>(childId),
      'role': serializer.toJson<String>(role),
      'type': serializer.toJson<String>(type),
      'status': serializer.toJson<String>(status),
    };
  }

  ParentLink copyWith({
    String? treeId,
    String? parentId,
    String? childId,
    String? role,
    String? type,
    String? status,
  }) => ParentLink(
    treeId: treeId ?? this.treeId,
    parentId: parentId ?? this.parentId,
    childId: childId ?? this.childId,
    role: role ?? this.role,
    type: type ?? this.type,
    status: status ?? this.status,
  );
  ParentLink copyWithCompanion(ParentLinksCompanion data) {
    return ParentLink(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      childId: data.childId.present ? data.childId.value : this.childId,
      role: data.role.present ? data.role.value : this.role,
      type: data.type.present ? data.type.value : this.type,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ParentLink(')
          ..write('treeId: $treeId, ')
          ..write('parentId: $parentId, ')
          ..write('childId: $childId, ')
          ..write('role: $role, ')
          ..write('type: $type, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(treeId, parentId, childId, role, type, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ParentLink &&
          other.treeId == this.treeId &&
          other.parentId == this.parentId &&
          other.childId == this.childId &&
          other.role == this.role &&
          other.type == this.type &&
          other.status == this.status);
}

class ParentLinksCompanion extends UpdateCompanion<ParentLink> {
  final Value<String> treeId;
  final Value<String> parentId;
  final Value<String> childId;
  final Value<String> role;
  final Value<String> type;
  final Value<String> status;
  final Value<int> rowid;
  const ParentLinksCompanion({
    this.treeId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.childId = const Value.absent(),
    this.role = const Value.absent(),
    this.type = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ParentLinksCompanion.insert({
    required String treeId,
    required String parentId,
    required String childId,
    required String role,
    required String type,
    required String status,
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       parentId = Value(parentId),
       childId = Value(childId),
       role = Value(role),
       type = Value(type),
       status = Value(status);
  static Insertable<ParentLink> custom({
    Expression<String>? treeId,
    Expression<String>? parentId,
    Expression<String>? childId,
    Expression<String>? role,
    Expression<String>? type,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (parentId != null) 'parent_id': parentId,
      if (childId != null) 'child_id': childId,
      if (role != null) 'role': role,
      if (type != null) 'type': type,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ParentLinksCompanion copyWith({
    Value<String>? treeId,
    Value<String>? parentId,
    Value<String>? childId,
    Value<String>? role,
    Value<String>? type,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return ParentLinksCompanion(
      treeId: treeId ?? this.treeId,
      parentId: parentId ?? this.parentId,
      childId: childId ?? this.childId,
      role: role ?? this.role,
      type: type ?? this.type,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (childId.present) {
      map['child_id'] = Variable<String>(childId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ParentLinksCompanion(')
          ..write('treeId: $treeId, ')
          ..write('parentId: $parentId, ')
          ..write('childId: $childId, ')
          ..write('role: $role, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UnionsTable extends Unions with TableInfo<$UnionsTable, Union> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personAIdMeta = const VerificationMeta(
    'personAId',
  );
  @override
  late final GeneratedColumn<String> personAId = GeneratedColumn<String>(
    'person_a_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personBIdMeta = const VerificationMeta(
    'personBId',
  );
  @override
  late final GeneratedColumn<String> personBId = GeneratedColumn<String>(
    'person_b_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _consummationMeta = const VerificationMeta(
    'consummation',
  );
  @override
  late final GeneratedColumn<String> consummation = GeneratedColumn<String>(
    'consummation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _acknowledgedClaimIdsMeta =
      const VerificationMeta('acknowledgedClaimIds');
  @override
  late final GeneratedColumn<String> acknowledgedClaimIds =
      GeneratedColumn<String>(
        'acknowledged_claim_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _startYearMeta = const VerificationMeta(
    'startYear',
  );
  @override
  late final GeneratedColumn<int> startYear = GeneratedColumn<int>(
    'start_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startMonthMeta = const VerificationMeta(
    'startMonth',
  );
  @override
  late final GeneratedColumn<int> startMonth = GeneratedColumn<int>(
    'start_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<int> startDay = GeneratedColumn<int>(
    'start_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startCalendarMeta = const VerificationMeta(
    'startCalendar',
  );
  @override
  late final GeneratedColumn<String> startCalendar = GeneratedColumn<String>(
    'start_calendar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startRawMeta = const VerificationMeta(
    'startRaw',
  );
  @override
  late final GeneratedColumn<String> startRaw = GeneratedColumn<String>(
    'start_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endYearMeta = const VerificationMeta(
    'endYear',
  );
  @override
  late final GeneratedColumn<int> endYear = GeneratedColumn<int>(
    'end_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endMonthMeta = const VerificationMeta(
    'endMonth',
  );
  @override
  late final GeneratedColumn<int> endMonth = GeneratedColumn<int>(
    'end_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endDayMeta = const VerificationMeta('endDay');
  @override
  late final GeneratedColumn<int> endDay = GeneratedColumn<int>(
    'end_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endCalendarMeta = const VerificationMeta(
    'endCalendar',
  );
  @override
  late final GeneratedColumn<String> endCalendar = GeneratedColumn<String>(
    'end_calendar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endRawMeta = const VerificationMeta('endRaw');
  @override
  late final GeneratedColumn<String> endRaw = GeneratedColumn<String>(
    'end_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    id,
    personAId,
    personBId,
    state,
    consummation,
    acknowledgedClaimIds,
    startYear,
    startMonth,
    startDay,
    startCalendar,
    startRaw,
    endYear,
    endMonth,
    endDay,
    endCalendar,
    endRaw,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Union> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('person_a_id')) {
      context.handle(
        _personAIdMeta,
        personAId.isAcceptableOrUnknown(data['person_a_id']!, _personAIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personAIdMeta);
    }
    if (data.containsKey('person_b_id')) {
      context.handle(
        _personBIdMeta,
        personBId.isAcceptableOrUnknown(data['person_b_id']!, _personBIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personBIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('consummation')) {
      context.handle(
        _consummationMeta,
        consummation.isAcceptableOrUnknown(
          data['consummation']!,
          _consummationMeta,
        ),
      );
    }
    if (data.containsKey('acknowledged_claim_ids')) {
      context.handle(
        _acknowledgedClaimIdsMeta,
        acknowledgedClaimIds.isAcceptableOrUnknown(
          data['acknowledged_claim_ids']!,
          _acknowledgedClaimIdsMeta,
        ),
      );
    }
    if (data.containsKey('start_year')) {
      context.handle(
        _startYearMeta,
        startYear.isAcceptableOrUnknown(data['start_year']!, _startYearMeta),
      );
    }
    if (data.containsKey('start_month')) {
      context.handle(
        _startMonthMeta,
        startMonth.isAcceptableOrUnknown(data['start_month']!, _startMonthMeta),
      );
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    }
    if (data.containsKey('start_calendar')) {
      context.handle(
        _startCalendarMeta,
        startCalendar.isAcceptableOrUnknown(
          data['start_calendar']!,
          _startCalendarMeta,
        ),
      );
    }
    if (data.containsKey('start_raw')) {
      context.handle(
        _startRawMeta,
        startRaw.isAcceptableOrUnknown(data['start_raw']!, _startRawMeta),
      );
    }
    if (data.containsKey('end_year')) {
      context.handle(
        _endYearMeta,
        endYear.isAcceptableOrUnknown(data['end_year']!, _endYearMeta),
      );
    }
    if (data.containsKey('end_month')) {
      context.handle(
        _endMonthMeta,
        endMonth.isAcceptableOrUnknown(data['end_month']!, _endMonthMeta),
      );
    }
    if (data.containsKey('end_day')) {
      context.handle(
        _endDayMeta,
        endDay.isAcceptableOrUnknown(data['end_day']!, _endDayMeta),
      );
    }
    if (data.containsKey('end_calendar')) {
      context.handle(
        _endCalendarMeta,
        endCalendar.isAcceptableOrUnknown(
          data['end_calendar']!,
          _endCalendarMeta,
        ),
      );
    }
    if (data.containsKey('end_raw')) {
      context.handle(
        _endRawMeta,
        endRaw.isAcceptableOrUnknown(data['end_raw']!, _endRawMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, id};
  @override
  Union map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Union(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      personAId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_a_id'],
      )!,
      personBId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_b_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      consummation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}consummation'],
      )!,
      acknowledgedClaimIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acknowledged_claim_ids'],
      )!,
      startYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_year'],
      ),
      startMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_month'],
      ),
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_day'],
      ),
      startCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_calendar'],
      ),
      startRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_raw'],
      ),
      endYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_year'],
      ),
      endMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_month'],
      ),
      endDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_day'],
      ),
      endCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_calendar'],
      ),
      endRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_raw'],
      ),
    );
  }

  @override
  $UnionsTable createAlias(String alias) {
    return $UnionsTable(attachedDatabase, alias);
  }
}

class Union extends DataClass implements Insertable<Union> {
  final String treeId;
  final String id;
  final String personAId;
  final String personBId;
  final String state;
  final String consummation;
  final String acknowledgedClaimIds;
  final int? startYear;
  final int? startMonth;
  final int? startDay;
  final String? startCalendar;
  final String? startRaw;
  final int? endYear;
  final int? endMonth;
  final int? endDay;
  final String? endCalendar;
  final String? endRaw;
  const Union({
    required this.treeId,
    required this.id,
    required this.personAId,
    required this.personBId,
    required this.state,
    required this.consummation,
    required this.acknowledgedClaimIds,
    this.startYear,
    this.startMonth,
    this.startDay,
    this.startCalendar,
    this.startRaw,
    this.endYear,
    this.endMonth,
    this.endDay,
    this.endCalendar,
    this.endRaw,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['id'] = Variable<String>(id);
    map['person_a_id'] = Variable<String>(personAId);
    map['person_b_id'] = Variable<String>(personBId);
    map['state'] = Variable<String>(state);
    map['consummation'] = Variable<String>(consummation);
    map['acknowledged_claim_ids'] = Variable<String>(acknowledgedClaimIds);
    if (!nullToAbsent || startYear != null) {
      map['start_year'] = Variable<int>(startYear);
    }
    if (!nullToAbsent || startMonth != null) {
      map['start_month'] = Variable<int>(startMonth);
    }
    if (!nullToAbsent || startDay != null) {
      map['start_day'] = Variable<int>(startDay);
    }
    if (!nullToAbsent || startCalendar != null) {
      map['start_calendar'] = Variable<String>(startCalendar);
    }
    if (!nullToAbsent || startRaw != null) {
      map['start_raw'] = Variable<String>(startRaw);
    }
    if (!nullToAbsent || endYear != null) {
      map['end_year'] = Variable<int>(endYear);
    }
    if (!nullToAbsent || endMonth != null) {
      map['end_month'] = Variable<int>(endMonth);
    }
    if (!nullToAbsent || endDay != null) {
      map['end_day'] = Variable<int>(endDay);
    }
    if (!nullToAbsent || endCalendar != null) {
      map['end_calendar'] = Variable<String>(endCalendar);
    }
    if (!nullToAbsent || endRaw != null) {
      map['end_raw'] = Variable<String>(endRaw);
    }
    return map;
  }

  UnionsCompanion toCompanion(bool nullToAbsent) {
    return UnionsCompanion(
      treeId: Value(treeId),
      id: Value(id),
      personAId: Value(personAId),
      personBId: Value(personBId),
      state: Value(state),
      consummation: Value(consummation),
      acknowledgedClaimIds: Value(acknowledgedClaimIds),
      startYear: startYear == null && nullToAbsent
          ? const Value.absent()
          : Value(startYear),
      startMonth: startMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(startMonth),
      startDay: startDay == null && nullToAbsent
          ? const Value.absent()
          : Value(startDay),
      startCalendar: startCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(startCalendar),
      startRaw: startRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(startRaw),
      endYear: endYear == null && nullToAbsent
          ? const Value.absent()
          : Value(endYear),
      endMonth: endMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(endMonth),
      endDay: endDay == null && nullToAbsent
          ? const Value.absent()
          : Value(endDay),
      endCalendar: endCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(endCalendar),
      endRaw: endRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(endRaw),
    );
  }

  factory Union.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Union(
      treeId: serializer.fromJson<String>(json['treeId']),
      id: serializer.fromJson<String>(json['id']),
      personAId: serializer.fromJson<String>(json['personAId']),
      personBId: serializer.fromJson<String>(json['personBId']),
      state: serializer.fromJson<String>(json['state']),
      consummation: serializer.fromJson<String>(json['consummation']),
      acknowledgedClaimIds: serializer.fromJson<String>(
        json['acknowledgedClaimIds'],
      ),
      startYear: serializer.fromJson<int?>(json['startYear']),
      startMonth: serializer.fromJson<int?>(json['startMonth']),
      startDay: serializer.fromJson<int?>(json['startDay']),
      startCalendar: serializer.fromJson<String?>(json['startCalendar']),
      startRaw: serializer.fromJson<String?>(json['startRaw']),
      endYear: serializer.fromJson<int?>(json['endYear']),
      endMonth: serializer.fromJson<int?>(json['endMonth']),
      endDay: serializer.fromJson<int?>(json['endDay']),
      endCalendar: serializer.fromJson<String?>(json['endCalendar']),
      endRaw: serializer.fromJson<String?>(json['endRaw']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'id': serializer.toJson<String>(id),
      'personAId': serializer.toJson<String>(personAId),
      'personBId': serializer.toJson<String>(personBId),
      'state': serializer.toJson<String>(state),
      'consummation': serializer.toJson<String>(consummation),
      'acknowledgedClaimIds': serializer.toJson<String>(acknowledgedClaimIds),
      'startYear': serializer.toJson<int?>(startYear),
      'startMonth': serializer.toJson<int?>(startMonth),
      'startDay': serializer.toJson<int?>(startDay),
      'startCalendar': serializer.toJson<String?>(startCalendar),
      'startRaw': serializer.toJson<String?>(startRaw),
      'endYear': serializer.toJson<int?>(endYear),
      'endMonth': serializer.toJson<int?>(endMonth),
      'endDay': serializer.toJson<int?>(endDay),
      'endCalendar': serializer.toJson<String?>(endCalendar),
      'endRaw': serializer.toJson<String?>(endRaw),
    };
  }

  Union copyWith({
    String? treeId,
    String? id,
    String? personAId,
    String? personBId,
    String? state,
    String? consummation,
    String? acknowledgedClaimIds,
    Value<int?> startYear = const Value.absent(),
    Value<int?> startMonth = const Value.absent(),
    Value<int?> startDay = const Value.absent(),
    Value<String?> startCalendar = const Value.absent(),
    Value<String?> startRaw = const Value.absent(),
    Value<int?> endYear = const Value.absent(),
    Value<int?> endMonth = const Value.absent(),
    Value<int?> endDay = const Value.absent(),
    Value<String?> endCalendar = const Value.absent(),
    Value<String?> endRaw = const Value.absent(),
  }) => Union(
    treeId: treeId ?? this.treeId,
    id: id ?? this.id,
    personAId: personAId ?? this.personAId,
    personBId: personBId ?? this.personBId,
    state: state ?? this.state,
    consummation: consummation ?? this.consummation,
    acknowledgedClaimIds: acknowledgedClaimIds ?? this.acknowledgedClaimIds,
    startYear: startYear.present ? startYear.value : this.startYear,
    startMonth: startMonth.present ? startMonth.value : this.startMonth,
    startDay: startDay.present ? startDay.value : this.startDay,
    startCalendar: startCalendar.present
        ? startCalendar.value
        : this.startCalendar,
    startRaw: startRaw.present ? startRaw.value : this.startRaw,
    endYear: endYear.present ? endYear.value : this.endYear,
    endMonth: endMonth.present ? endMonth.value : this.endMonth,
    endDay: endDay.present ? endDay.value : this.endDay,
    endCalendar: endCalendar.present ? endCalendar.value : this.endCalendar,
    endRaw: endRaw.present ? endRaw.value : this.endRaw,
  );
  Union copyWithCompanion(UnionsCompanion data) {
    return Union(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      id: data.id.present ? data.id.value : this.id,
      personAId: data.personAId.present ? data.personAId.value : this.personAId,
      personBId: data.personBId.present ? data.personBId.value : this.personBId,
      state: data.state.present ? data.state.value : this.state,
      consummation: data.consummation.present
          ? data.consummation.value
          : this.consummation,
      acknowledgedClaimIds: data.acknowledgedClaimIds.present
          ? data.acknowledgedClaimIds.value
          : this.acknowledgedClaimIds,
      startYear: data.startYear.present ? data.startYear.value : this.startYear,
      startMonth: data.startMonth.present
          ? data.startMonth.value
          : this.startMonth,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      startCalendar: data.startCalendar.present
          ? data.startCalendar.value
          : this.startCalendar,
      startRaw: data.startRaw.present ? data.startRaw.value : this.startRaw,
      endYear: data.endYear.present ? data.endYear.value : this.endYear,
      endMonth: data.endMonth.present ? data.endMonth.value : this.endMonth,
      endDay: data.endDay.present ? data.endDay.value : this.endDay,
      endCalendar: data.endCalendar.present
          ? data.endCalendar.value
          : this.endCalendar,
      endRaw: data.endRaw.present ? data.endRaw.value : this.endRaw,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Union(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('personAId: $personAId, ')
          ..write('personBId: $personBId, ')
          ..write('state: $state, ')
          ..write('consummation: $consummation, ')
          ..write('acknowledgedClaimIds: $acknowledgedClaimIds, ')
          ..write('startYear: $startYear, ')
          ..write('startMonth: $startMonth, ')
          ..write('startDay: $startDay, ')
          ..write('startCalendar: $startCalendar, ')
          ..write('startRaw: $startRaw, ')
          ..write('endYear: $endYear, ')
          ..write('endMonth: $endMonth, ')
          ..write('endDay: $endDay, ')
          ..write('endCalendar: $endCalendar, ')
          ..write('endRaw: $endRaw')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    treeId,
    id,
    personAId,
    personBId,
    state,
    consummation,
    acknowledgedClaimIds,
    startYear,
    startMonth,
    startDay,
    startCalendar,
    startRaw,
    endYear,
    endMonth,
    endDay,
    endCalendar,
    endRaw,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Union &&
          other.treeId == this.treeId &&
          other.id == this.id &&
          other.personAId == this.personAId &&
          other.personBId == this.personBId &&
          other.state == this.state &&
          other.consummation == this.consummation &&
          other.acknowledgedClaimIds == this.acknowledgedClaimIds &&
          other.startYear == this.startYear &&
          other.startMonth == this.startMonth &&
          other.startDay == this.startDay &&
          other.startCalendar == this.startCalendar &&
          other.startRaw == this.startRaw &&
          other.endYear == this.endYear &&
          other.endMonth == this.endMonth &&
          other.endDay == this.endDay &&
          other.endCalendar == this.endCalendar &&
          other.endRaw == this.endRaw);
}

class UnionsCompanion extends UpdateCompanion<Union> {
  final Value<String> treeId;
  final Value<String> id;
  final Value<String> personAId;
  final Value<String> personBId;
  final Value<String> state;
  final Value<String> consummation;
  final Value<String> acknowledgedClaimIds;
  final Value<int?> startYear;
  final Value<int?> startMonth;
  final Value<int?> startDay;
  final Value<String?> startCalendar;
  final Value<String?> startRaw;
  final Value<int?> endYear;
  final Value<int?> endMonth;
  final Value<int?> endDay;
  final Value<String?> endCalendar;
  final Value<String?> endRaw;
  final Value<int> rowid;
  const UnionsCompanion({
    this.treeId = const Value.absent(),
    this.id = const Value.absent(),
    this.personAId = const Value.absent(),
    this.personBId = const Value.absent(),
    this.state = const Value.absent(),
    this.consummation = const Value.absent(),
    this.acknowledgedClaimIds = const Value.absent(),
    this.startYear = const Value.absent(),
    this.startMonth = const Value.absent(),
    this.startDay = const Value.absent(),
    this.startCalendar = const Value.absent(),
    this.startRaw = const Value.absent(),
    this.endYear = const Value.absent(),
    this.endMonth = const Value.absent(),
    this.endDay = const Value.absent(),
    this.endCalendar = const Value.absent(),
    this.endRaw = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UnionsCompanion.insert({
    required String treeId,
    required String id,
    required String personAId,
    required String personBId,
    required String state,
    this.consummation = const Value.absent(),
    this.acknowledgedClaimIds = const Value.absent(),
    this.startYear = const Value.absent(),
    this.startMonth = const Value.absent(),
    this.startDay = const Value.absent(),
    this.startCalendar = const Value.absent(),
    this.startRaw = const Value.absent(),
    this.endYear = const Value.absent(),
    this.endMonth = const Value.absent(),
    this.endDay = const Value.absent(),
    this.endCalendar = const Value.absent(),
    this.endRaw = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       id = Value(id),
       personAId = Value(personAId),
       personBId = Value(personBId),
       state = Value(state);
  static Insertable<Union> custom({
    Expression<String>? treeId,
    Expression<String>? id,
    Expression<String>? personAId,
    Expression<String>? personBId,
    Expression<String>? state,
    Expression<String>? consummation,
    Expression<String>? acknowledgedClaimIds,
    Expression<int>? startYear,
    Expression<int>? startMonth,
    Expression<int>? startDay,
    Expression<String>? startCalendar,
    Expression<String>? startRaw,
    Expression<int>? endYear,
    Expression<int>? endMonth,
    Expression<int>? endDay,
    Expression<String>? endCalendar,
    Expression<String>? endRaw,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (id != null) 'id': id,
      if (personAId != null) 'person_a_id': personAId,
      if (personBId != null) 'person_b_id': personBId,
      if (state != null) 'state': state,
      if (consummation != null) 'consummation': consummation,
      if (acknowledgedClaimIds != null)
        'acknowledged_claim_ids': acknowledgedClaimIds,
      if (startYear != null) 'start_year': startYear,
      if (startMonth != null) 'start_month': startMonth,
      if (startDay != null) 'start_day': startDay,
      if (startCalendar != null) 'start_calendar': startCalendar,
      if (startRaw != null) 'start_raw': startRaw,
      if (endYear != null) 'end_year': endYear,
      if (endMonth != null) 'end_month': endMonth,
      if (endDay != null) 'end_day': endDay,
      if (endCalendar != null) 'end_calendar': endCalendar,
      if (endRaw != null) 'end_raw': endRaw,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UnionsCompanion copyWith({
    Value<String>? treeId,
    Value<String>? id,
    Value<String>? personAId,
    Value<String>? personBId,
    Value<String>? state,
    Value<String>? consummation,
    Value<String>? acknowledgedClaimIds,
    Value<int?>? startYear,
    Value<int?>? startMonth,
    Value<int?>? startDay,
    Value<String?>? startCalendar,
    Value<String?>? startRaw,
    Value<int?>? endYear,
    Value<int?>? endMonth,
    Value<int?>? endDay,
    Value<String?>? endCalendar,
    Value<String?>? endRaw,
    Value<int>? rowid,
  }) {
    return UnionsCompanion(
      treeId: treeId ?? this.treeId,
      id: id ?? this.id,
      personAId: personAId ?? this.personAId,
      personBId: personBId ?? this.personBId,
      state: state ?? this.state,
      consummation: consummation ?? this.consummation,
      acknowledgedClaimIds: acknowledgedClaimIds ?? this.acknowledgedClaimIds,
      startYear: startYear ?? this.startYear,
      startMonth: startMonth ?? this.startMonth,
      startDay: startDay ?? this.startDay,
      startCalendar: startCalendar ?? this.startCalendar,
      startRaw: startRaw ?? this.startRaw,
      endYear: endYear ?? this.endYear,
      endMonth: endMonth ?? this.endMonth,
      endDay: endDay ?? this.endDay,
      endCalendar: endCalendar ?? this.endCalendar,
      endRaw: endRaw ?? this.endRaw,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (personAId.present) {
      map['person_a_id'] = Variable<String>(personAId.value);
    }
    if (personBId.present) {
      map['person_b_id'] = Variable<String>(personBId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (consummation.present) {
      map['consummation'] = Variable<String>(consummation.value);
    }
    if (acknowledgedClaimIds.present) {
      map['acknowledged_claim_ids'] = Variable<String>(
        acknowledgedClaimIds.value,
      );
    }
    if (startYear.present) {
      map['start_year'] = Variable<int>(startYear.value);
    }
    if (startMonth.present) {
      map['start_month'] = Variable<int>(startMonth.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<int>(startDay.value);
    }
    if (startCalendar.present) {
      map['start_calendar'] = Variable<String>(startCalendar.value);
    }
    if (startRaw.present) {
      map['start_raw'] = Variable<String>(startRaw.value);
    }
    if (endYear.present) {
      map['end_year'] = Variable<int>(endYear.value);
    }
    if (endMonth.present) {
      map['end_month'] = Variable<int>(endMonth.value);
    }
    if (endDay.present) {
      map['end_day'] = Variable<int>(endDay.value);
    }
    if (endCalendar.present) {
      map['end_calendar'] = Variable<String>(endCalendar.value);
    }
    if (endRaw.present) {
      map['end_raw'] = Variable<String>(endRaw.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnionsCompanion(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('personAId: $personAId, ')
          ..write('personBId: $personBId, ')
          ..write('state: $state, ')
          ..write('consummation: $consummation, ')
          ..write('acknowledgedClaimIds: $acknowledgedClaimIds, ')
          ..write('startYear: $startYear, ')
          ..write('startMonth: $startMonth, ')
          ..write('startDay: $startDay, ')
          ..write('startCalendar: $startCalendar, ')
          ..write('startRaw: $startRaw, ')
          ..write('endYear: $endYear, ')
          ..write('endMonth: $endMonth, ')
          ..write('endDay: $endDay, ')
          ..write('endCalendar: $endCalendar, ')
          ..write('endRaw: $endRaw, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClaimsTable extends Claims with TableInfo<$ClaimsTable, Claim> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClaimsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativeIdMeta = const VerificationMeta(
    'relativeId',
  );
  @override
  late final GeneratedColumn<String> relativeId = GeneratedColumn<String>(
    'relative_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relationMeta = const VerificationMeta(
    'relation',
  );
  @override
  late final GeneratedColumn<String> relation = GeneratedColumn<String>(
    'relation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    id,
    subjectId,
    relativeId,
    relation,
    source,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'claims';
  @override
  VerificationContext validateIntegrity(
    Insertable<Claim> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('relative_id')) {
      context.handle(
        _relativeIdMeta,
        relativeId.isAcceptableOrUnknown(data['relative_id']!, _relativeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_relativeIdMeta);
    }
    if (data.containsKey('relation')) {
      context.handle(
        _relationMeta,
        relation.isAcceptableOrUnknown(data['relation']!, _relationMeta),
      );
    } else if (isInserting) {
      context.missing(_relationMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, id};
  @override
  Claim map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Claim(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      relativeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_id'],
      )!,
      relation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relation'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $ClaimsTable createAlias(String alias) {
    return $ClaimsTable(attachedDatabase, alias);
  }
}

class Claim extends DataClass implements Insertable<Claim> {
  final String treeId;
  final String id;
  final String subjectId;
  final String relativeId;
  final String relation;
  final String source;
  final String status;
  const Claim({
    required this.treeId,
    required this.id,
    required this.subjectId,
    required this.relativeId,
    required this.relation,
    required this.source,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['id'] = Variable<String>(id);
    map['subject_id'] = Variable<String>(subjectId);
    map['relative_id'] = Variable<String>(relativeId);
    map['relation'] = Variable<String>(relation);
    map['source'] = Variable<String>(source);
    map['status'] = Variable<String>(status);
    return map;
  }

  ClaimsCompanion toCompanion(bool nullToAbsent) {
    return ClaimsCompanion(
      treeId: Value(treeId),
      id: Value(id),
      subjectId: Value(subjectId),
      relativeId: Value(relativeId),
      relation: Value(relation),
      source: Value(source),
      status: Value(status),
    );
  }

  factory Claim.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Claim(
      treeId: serializer.fromJson<String>(json['treeId']),
      id: serializer.fromJson<String>(json['id']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      relativeId: serializer.fromJson<String>(json['relativeId']),
      relation: serializer.fromJson<String>(json['relation']),
      source: serializer.fromJson<String>(json['source']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'id': serializer.toJson<String>(id),
      'subjectId': serializer.toJson<String>(subjectId),
      'relativeId': serializer.toJson<String>(relativeId),
      'relation': serializer.toJson<String>(relation),
      'source': serializer.toJson<String>(source),
      'status': serializer.toJson<String>(status),
    };
  }

  Claim copyWith({
    String? treeId,
    String? id,
    String? subjectId,
    String? relativeId,
    String? relation,
    String? source,
    String? status,
  }) => Claim(
    treeId: treeId ?? this.treeId,
    id: id ?? this.id,
    subjectId: subjectId ?? this.subjectId,
    relativeId: relativeId ?? this.relativeId,
    relation: relation ?? this.relation,
    source: source ?? this.source,
    status: status ?? this.status,
  );
  Claim copyWithCompanion(ClaimsCompanion data) {
    return Claim(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      id: data.id.present ? data.id.value : this.id,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      relativeId: data.relativeId.present
          ? data.relativeId.value
          : this.relativeId,
      relation: data.relation.present ? data.relation.value : this.relation,
      source: data.source.present ? data.source.value : this.source,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Claim(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('relativeId: $relativeId, ')
          ..write('relation: $relation, ')
          ..write('source: $source, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(treeId, id, subjectId, relativeId, relation, source, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Claim &&
          other.treeId == this.treeId &&
          other.id == this.id &&
          other.subjectId == this.subjectId &&
          other.relativeId == this.relativeId &&
          other.relation == this.relation &&
          other.source == this.source &&
          other.status == this.status);
}

class ClaimsCompanion extends UpdateCompanion<Claim> {
  final Value<String> treeId;
  final Value<String> id;
  final Value<String> subjectId;
  final Value<String> relativeId;
  final Value<String> relation;
  final Value<String> source;
  final Value<String> status;
  final Value<int> rowid;
  const ClaimsCompanion({
    this.treeId = const Value.absent(),
    this.id = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.relativeId = const Value.absent(),
    this.relation = const Value.absent(),
    this.source = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClaimsCompanion.insert({
    required String treeId,
    required String id,
    required String subjectId,
    required String relativeId,
    required String relation,
    required String source,
    required String status,
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       id = Value(id),
       subjectId = Value(subjectId),
       relativeId = Value(relativeId),
       relation = Value(relation),
       source = Value(source),
       status = Value(status);
  static Insertable<Claim> custom({
    Expression<String>? treeId,
    Expression<String>? id,
    Expression<String>? subjectId,
    Expression<String>? relativeId,
    Expression<String>? relation,
    Expression<String>? source,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (id != null) 'id': id,
      if (subjectId != null) 'subject_id': subjectId,
      if (relativeId != null) 'relative_id': relativeId,
      if (relation != null) 'relation': relation,
      if (source != null) 'source': source,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClaimsCompanion copyWith({
    Value<String>? treeId,
    Value<String>? id,
    Value<String>? subjectId,
    Value<String>? relativeId,
    Value<String>? relation,
    Value<String>? source,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return ClaimsCompanion(
      treeId: treeId ?? this.treeId,
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      relativeId: relativeId ?? this.relativeId,
      relation: relation ?? this.relation,
      source: source ?? this.source,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (relativeId.present) {
      map['relative_id'] = Variable<String>(relativeId.value);
    }
    if (relation.present) {
      map['relation'] = Variable<String>(relation.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClaimsCompanion(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('relativeId: $relativeId, ')
          ..write('relation: $relation, ')
          ..write('source: $source, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DuplicateSuspicionsTable extends DuplicateSuspicions
    with TableInfo<$DuplicateSuspicionsTable, DuplicateSuspicion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DuplicateSuspicionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstPersonIdMeta = const VerificationMeta(
    'firstPersonId',
  );
  @override
  late final GeneratedColumn<String> firstPersonId = GeneratedColumn<String>(
    'first_person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _secondPersonIdMeta = const VerificationMeta(
    'secondPersonId',
  );
  @override
  late final GeneratedColumn<String> secondPersonId = GeneratedColumn<String>(
    'second_person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    id,
    firstPersonId,
    secondPersonId,
    source,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'duplicate_suspicions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DuplicateSuspicion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('first_person_id')) {
      context.handle(
        _firstPersonIdMeta,
        firstPersonId.isAcceptableOrUnknown(
          data['first_person_id']!,
          _firstPersonIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstPersonIdMeta);
    }
    if (data.containsKey('second_person_id')) {
      context.handle(
        _secondPersonIdMeta,
        secondPersonId.isAcceptableOrUnknown(
          data['second_person_id']!,
          _secondPersonIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_secondPersonIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, id};
  @override
  DuplicateSuspicion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DuplicateSuspicion(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      firstPersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}first_person_id'],
      )!,
      secondPersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}second_person_id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $DuplicateSuspicionsTable createAlias(String alias) {
    return $DuplicateSuspicionsTable(attachedDatabase, alias);
  }
}

class DuplicateSuspicion extends DataClass
    implements Insertable<DuplicateSuspicion> {
  final String treeId;
  final String id;
  final String firstPersonId;
  final String secondPersonId;
  final String source;
  const DuplicateSuspicion({
    required this.treeId,
    required this.id,
    required this.firstPersonId,
    required this.secondPersonId,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['id'] = Variable<String>(id);
    map['first_person_id'] = Variable<String>(firstPersonId);
    map['second_person_id'] = Variable<String>(secondPersonId);
    map['source'] = Variable<String>(source);
    return map;
  }

  DuplicateSuspicionsCompanion toCompanion(bool nullToAbsent) {
    return DuplicateSuspicionsCompanion(
      treeId: Value(treeId),
      id: Value(id),
      firstPersonId: Value(firstPersonId),
      secondPersonId: Value(secondPersonId),
      source: Value(source),
    );
  }

  factory DuplicateSuspicion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DuplicateSuspicion(
      treeId: serializer.fromJson<String>(json['treeId']),
      id: serializer.fromJson<String>(json['id']),
      firstPersonId: serializer.fromJson<String>(json['firstPersonId']),
      secondPersonId: serializer.fromJson<String>(json['secondPersonId']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'id': serializer.toJson<String>(id),
      'firstPersonId': serializer.toJson<String>(firstPersonId),
      'secondPersonId': serializer.toJson<String>(secondPersonId),
      'source': serializer.toJson<String>(source),
    };
  }

  DuplicateSuspicion copyWith({
    String? treeId,
    String? id,
    String? firstPersonId,
    String? secondPersonId,
    String? source,
  }) => DuplicateSuspicion(
    treeId: treeId ?? this.treeId,
    id: id ?? this.id,
    firstPersonId: firstPersonId ?? this.firstPersonId,
    secondPersonId: secondPersonId ?? this.secondPersonId,
    source: source ?? this.source,
  );
  DuplicateSuspicion copyWithCompanion(DuplicateSuspicionsCompanion data) {
    return DuplicateSuspicion(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      id: data.id.present ? data.id.value : this.id,
      firstPersonId: data.firstPersonId.present
          ? data.firstPersonId.value
          : this.firstPersonId,
      secondPersonId: data.secondPersonId.present
          ? data.secondPersonId.value
          : this.secondPersonId,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DuplicateSuspicion(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('firstPersonId: $firstPersonId, ')
          ..write('secondPersonId: $secondPersonId, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(treeId, id, firstPersonId, secondPersonId, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DuplicateSuspicion &&
          other.treeId == this.treeId &&
          other.id == this.id &&
          other.firstPersonId == this.firstPersonId &&
          other.secondPersonId == this.secondPersonId &&
          other.source == this.source);
}

class DuplicateSuspicionsCompanion extends UpdateCompanion<DuplicateSuspicion> {
  final Value<String> treeId;
  final Value<String> id;
  final Value<String> firstPersonId;
  final Value<String> secondPersonId;
  final Value<String> source;
  final Value<int> rowid;
  const DuplicateSuspicionsCompanion({
    this.treeId = const Value.absent(),
    this.id = const Value.absent(),
    this.firstPersonId = const Value.absent(),
    this.secondPersonId = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DuplicateSuspicionsCompanion.insert({
    required String treeId,
    required String id,
    required String firstPersonId,
    required String secondPersonId,
    required String source,
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       id = Value(id),
       firstPersonId = Value(firstPersonId),
       secondPersonId = Value(secondPersonId),
       source = Value(source);
  static Insertable<DuplicateSuspicion> custom({
    Expression<String>? treeId,
    Expression<String>? id,
    Expression<String>? firstPersonId,
    Expression<String>? secondPersonId,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (id != null) 'id': id,
      if (firstPersonId != null) 'first_person_id': firstPersonId,
      if (secondPersonId != null) 'second_person_id': secondPersonId,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DuplicateSuspicionsCompanion copyWith({
    Value<String>? treeId,
    Value<String>? id,
    Value<String>? firstPersonId,
    Value<String>? secondPersonId,
    Value<String>? source,
    Value<int>? rowid,
  }) {
    return DuplicateSuspicionsCompanion(
      treeId: treeId ?? this.treeId,
      id: id ?? this.id,
      firstPersonId: firstPersonId ?? this.firstPersonId,
      secondPersonId: secondPersonId ?? this.secondPersonId,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (firstPersonId.present) {
      map['first_person_id'] = Variable<String>(firstPersonId.value);
    }
    if (secondPersonId.present) {
      map['second_person_id'] = Variable<String>(secondPersonId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DuplicateSuspicionsCompanion(')
          ..write('treeId: $treeId, ')
          ..write('id: $id, ')
          ..write('firstPersonId: $firstPersonId, ')
          ..write('secondPersonId: $secondPersonId, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BreastfeedingLinksTable extends BreastfeedingLinks
    with TableInfo<$BreastfeedingLinksTable, BreastfeedingLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BreastfeedingLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _childIdMeta = const VerificationMeta(
    'childId',
  );
  @override
  late final GeneratedColumn<String> childId = GeneratedColumn<String>(
    'child_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wetNurseIdMeta = const VerificationMeta(
    'wetNurseId',
  );
  @override
  late final GeneratedColumn<String> wetNurseId = GeneratedColumn<String>(
    'wet_nurse_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wetNurseHusbandIdMeta = const VerificationMeta(
    'wetNurseHusbandId',
  );
  @override
  late final GeneratedColumn<String> wetNurseHusbandId =
      GeneratedColumn<String>(
        'wet_nurse_husband_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    childId,
    wetNurseId,
    wetNurseHusbandId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'breastfeeding_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<BreastfeedingLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('child_id')) {
      context.handle(
        _childIdMeta,
        childId.isAcceptableOrUnknown(data['child_id']!, _childIdMeta),
      );
    } else if (isInserting) {
      context.missing(_childIdMeta);
    }
    if (data.containsKey('wet_nurse_id')) {
      context.handle(
        _wetNurseIdMeta,
        wetNurseId.isAcceptableOrUnknown(
          data['wet_nurse_id']!,
          _wetNurseIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_wetNurseIdMeta);
    }
    if (data.containsKey('wet_nurse_husband_id')) {
      context.handle(
        _wetNurseHusbandIdMeta,
        wetNurseHusbandId.isAcceptableOrUnknown(
          data['wet_nurse_husband_id']!,
          _wetNurseHusbandIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, childId, wetNurseId};
  @override
  BreastfeedingLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BreastfeedingLink(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      childId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_id'],
      )!,
      wetNurseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wet_nurse_id'],
      )!,
      wetNurseHusbandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wet_nurse_husband_id'],
      ),
    );
  }

  @override
  $BreastfeedingLinksTable createAlias(String alias) {
    return $BreastfeedingLinksTable(attachedDatabase, alias);
  }
}

class BreastfeedingLink extends DataClass
    implements Insertable<BreastfeedingLink> {
  final String treeId;
  final String childId;
  final String wetNurseId;
  final String? wetNurseHusbandId;
  const BreastfeedingLink({
    required this.treeId,
    required this.childId,
    required this.wetNurseId,
    this.wetNurseHusbandId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['child_id'] = Variable<String>(childId);
    map['wet_nurse_id'] = Variable<String>(wetNurseId);
    if (!nullToAbsent || wetNurseHusbandId != null) {
      map['wet_nurse_husband_id'] = Variable<String>(wetNurseHusbandId);
    }
    return map;
  }

  BreastfeedingLinksCompanion toCompanion(bool nullToAbsent) {
    return BreastfeedingLinksCompanion(
      treeId: Value(treeId),
      childId: Value(childId),
      wetNurseId: Value(wetNurseId),
      wetNurseHusbandId: wetNurseHusbandId == null && nullToAbsent
          ? const Value.absent()
          : Value(wetNurseHusbandId),
    );
  }

  factory BreastfeedingLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BreastfeedingLink(
      treeId: serializer.fromJson<String>(json['treeId']),
      childId: serializer.fromJson<String>(json['childId']),
      wetNurseId: serializer.fromJson<String>(json['wetNurseId']),
      wetNurseHusbandId: serializer.fromJson<String?>(
        json['wetNurseHusbandId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'childId': serializer.toJson<String>(childId),
      'wetNurseId': serializer.toJson<String>(wetNurseId),
      'wetNurseHusbandId': serializer.toJson<String?>(wetNurseHusbandId),
    };
  }

  BreastfeedingLink copyWith({
    String? treeId,
    String? childId,
    String? wetNurseId,
    Value<String?> wetNurseHusbandId = const Value.absent(),
  }) => BreastfeedingLink(
    treeId: treeId ?? this.treeId,
    childId: childId ?? this.childId,
    wetNurseId: wetNurseId ?? this.wetNurseId,
    wetNurseHusbandId: wetNurseHusbandId.present
        ? wetNurseHusbandId.value
        : this.wetNurseHusbandId,
  );
  BreastfeedingLink copyWithCompanion(BreastfeedingLinksCompanion data) {
    return BreastfeedingLink(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      childId: data.childId.present ? data.childId.value : this.childId,
      wetNurseId: data.wetNurseId.present
          ? data.wetNurseId.value
          : this.wetNurseId,
      wetNurseHusbandId: data.wetNurseHusbandId.present
          ? data.wetNurseHusbandId.value
          : this.wetNurseHusbandId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BreastfeedingLink(')
          ..write('treeId: $treeId, ')
          ..write('childId: $childId, ')
          ..write('wetNurseId: $wetNurseId, ')
          ..write('wetNurseHusbandId: $wetNurseHusbandId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(treeId, childId, wetNurseId, wetNurseHusbandId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BreastfeedingLink &&
          other.treeId == this.treeId &&
          other.childId == this.childId &&
          other.wetNurseId == this.wetNurseId &&
          other.wetNurseHusbandId == this.wetNurseHusbandId);
}

class BreastfeedingLinksCompanion extends UpdateCompanion<BreastfeedingLink> {
  final Value<String> treeId;
  final Value<String> childId;
  final Value<String> wetNurseId;
  final Value<String?> wetNurseHusbandId;
  final Value<int> rowid;
  const BreastfeedingLinksCompanion({
    this.treeId = const Value.absent(),
    this.childId = const Value.absent(),
    this.wetNurseId = const Value.absent(),
    this.wetNurseHusbandId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BreastfeedingLinksCompanion.insert({
    required String treeId,
    required String childId,
    required String wetNurseId,
    this.wetNurseHusbandId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       childId = Value(childId),
       wetNurseId = Value(wetNurseId);
  static Insertable<BreastfeedingLink> custom({
    Expression<String>? treeId,
    Expression<String>? childId,
    Expression<String>? wetNurseId,
    Expression<String>? wetNurseHusbandId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (childId != null) 'child_id': childId,
      if (wetNurseId != null) 'wet_nurse_id': wetNurseId,
      if (wetNurseHusbandId != null) 'wet_nurse_husband_id': wetNurseHusbandId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BreastfeedingLinksCompanion copyWith({
    Value<String>? treeId,
    Value<String>? childId,
    Value<String>? wetNurseId,
    Value<String?>? wetNurseHusbandId,
    Value<int>? rowid,
  }) {
    return BreastfeedingLinksCompanion(
      treeId: treeId ?? this.treeId,
      childId: childId ?? this.childId,
      wetNurseId: wetNurseId ?? this.wetNurseId,
      wetNurseHusbandId: wetNurseHusbandId ?? this.wetNurseHusbandId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (childId.present) {
      map['child_id'] = Variable<String>(childId.value);
    }
    if (wetNurseId.present) {
      map['wet_nurse_id'] = Variable<String>(wetNurseId.value);
    }
    if (wetNurseHusbandId.present) {
      map['wet_nurse_husband_id'] = Variable<String>(wetNurseHusbandId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BreastfeedingLinksCompanion(')
          ..write('treeId: $treeId, ')
          ..write('childId: $childId, ')
          ..write('wetNurseId: $wetNurseId, ')
          ..write('wetNurseHusbandId: $wetNurseHusbandId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MergeRecordsTable extends MergeRecords
    with TableInfo<$MergeRecordsTable, MergeRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MergeRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _treeIdMeta = const VerificationMeta('treeId');
  @override
  late final GeneratedColumn<String> treeId = GeneratedColumn<String>(
    'tree_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keptPersonIdMeta = const VerificationMeta(
    'keptPersonId',
  );
  @override
  late final GeneratedColumn<String> keptPersonId = GeneratedColumn<String>(
    'kept_person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _duplicatePersonIdMeta = const VerificationMeta(
    'duplicatePersonId',
  );
  @override
  late final GeneratedColumn<String> duplicatePersonId =
      GeneratedColumn<String>(
        'duplicate_person_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    treeId,
    seq,
    keptPersonId,
    duplicatePersonId,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merge_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<MergeRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('tree_id')) {
      context.handle(
        _treeIdMeta,
        treeId.isAcceptableOrUnknown(data['tree_id']!, _treeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_treeIdMeta);
    }
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    } else if (isInserting) {
      context.missing(_seqMeta);
    }
    if (data.containsKey('kept_person_id')) {
      context.handle(
        _keptPersonIdMeta,
        keptPersonId.isAcceptableOrUnknown(
          data['kept_person_id']!,
          _keptPersonIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_keptPersonIdMeta);
    }
    if (data.containsKey('duplicate_person_id')) {
      context.handle(
        _duplicatePersonIdMeta,
        duplicatePersonId.isAcceptableOrUnknown(
          data['duplicate_person_id']!,
          _duplicatePersonIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_duplicatePersonIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {treeId, seq};
  @override
  MergeRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MergeRecord(
      treeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tree_id'],
      )!,
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      keptPersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kept_person_id'],
      )!,
      duplicatePersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}duplicate_person_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $MergeRecordsTable createAlias(String alias) {
    return $MergeRecordsTable(attachedDatabase, alias);
  }
}

class MergeRecord extends DataClass implements Insertable<MergeRecord> {
  final String treeId;
  final int seq;
  final String keptPersonId;
  final String duplicatePersonId;
  final String payload;
  const MergeRecord({
    required this.treeId,
    required this.seq,
    required this.keptPersonId,
    required this.duplicatePersonId,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['tree_id'] = Variable<String>(treeId);
    map['seq'] = Variable<int>(seq);
    map['kept_person_id'] = Variable<String>(keptPersonId);
    map['duplicate_person_id'] = Variable<String>(duplicatePersonId);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  MergeRecordsCompanion toCompanion(bool nullToAbsent) {
    return MergeRecordsCompanion(
      treeId: Value(treeId),
      seq: Value(seq),
      keptPersonId: Value(keptPersonId),
      duplicatePersonId: Value(duplicatePersonId),
      payload: Value(payload),
    );
  }

  factory MergeRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MergeRecord(
      treeId: serializer.fromJson<String>(json['treeId']),
      seq: serializer.fromJson<int>(json['seq']),
      keptPersonId: serializer.fromJson<String>(json['keptPersonId']),
      duplicatePersonId: serializer.fromJson<String>(json['duplicatePersonId']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'treeId': serializer.toJson<String>(treeId),
      'seq': serializer.toJson<int>(seq),
      'keptPersonId': serializer.toJson<String>(keptPersonId),
      'duplicatePersonId': serializer.toJson<String>(duplicatePersonId),
      'payload': serializer.toJson<String>(payload),
    };
  }

  MergeRecord copyWith({
    String? treeId,
    int? seq,
    String? keptPersonId,
    String? duplicatePersonId,
    String? payload,
  }) => MergeRecord(
    treeId: treeId ?? this.treeId,
    seq: seq ?? this.seq,
    keptPersonId: keptPersonId ?? this.keptPersonId,
    duplicatePersonId: duplicatePersonId ?? this.duplicatePersonId,
    payload: payload ?? this.payload,
  );
  MergeRecord copyWithCompanion(MergeRecordsCompanion data) {
    return MergeRecord(
      treeId: data.treeId.present ? data.treeId.value : this.treeId,
      seq: data.seq.present ? data.seq.value : this.seq,
      keptPersonId: data.keptPersonId.present
          ? data.keptPersonId.value
          : this.keptPersonId,
      duplicatePersonId: data.duplicatePersonId.present
          ? data.duplicatePersonId.value
          : this.duplicatePersonId,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MergeRecord(')
          ..write('treeId: $treeId, ')
          ..write('seq: $seq, ')
          ..write('keptPersonId: $keptPersonId, ')
          ..write('duplicatePersonId: $duplicatePersonId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(treeId, seq, keptPersonId, duplicatePersonId, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MergeRecord &&
          other.treeId == this.treeId &&
          other.seq == this.seq &&
          other.keptPersonId == this.keptPersonId &&
          other.duplicatePersonId == this.duplicatePersonId &&
          other.payload == this.payload);
}

class MergeRecordsCompanion extends UpdateCompanion<MergeRecord> {
  final Value<String> treeId;
  final Value<int> seq;
  final Value<String> keptPersonId;
  final Value<String> duplicatePersonId;
  final Value<String> payload;
  final Value<int> rowid;
  const MergeRecordsCompanion({
    this.treeId = const Value.absent(),
    this.seq = const Value.absent(),
    this.keptPersonId = const Value.absent(),
    this.duplicatePersonId = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MergeRecordsCompanion.insert({
    required String treeId,
    required int seq,
    required String keptPersonId,
    required String duplicatePersonId,
    required String payload,
    this.rowid = const Value.absent(),
  }) : treeId = Value(treeId),
       seq = Value(seq),
       keptPersonId = Value(keptPersonId),
       duplicatePersonId = Value(duplicatePersonId),
       payload = Value(payload);
  static Insertable<MergeRecord> custom({
    Expression<String>? treeId,
    Expression<int>? seq,
    Expression<String>? keptPersonId,
    Expression<String>? duplicatePersonId,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (treeId != null) 'tree_id': treeId,
      if (seq != null) 'seq': seq,
      if (keptPersonId != null) 'kept_person_id': keptPersonId,
      if (duplicatePersonId != null) 'duplicate_person_id': duplicatePersonId,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MergeRecordsCompanion copyWith({
    Value<String>? treeId,
    Value<int>? seq,
    Value<String>? keptPersonId,
    Value<String>? duplicatePersonId,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return MergeRecordsCompanion(
      treeId: treeId ?? this.treeId,
      seq: seq ?? this.seq,
      keptPersonId: keptPersonId ?? this.keptPersonId,
      duplicatePersonId: duplicatePersonId ?? this.duplicatePersonId,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (treeId.present) {
      map['tree_id'] = Variable<String>(treeId.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (keptPersonId.present) {
      map['kept_person_id'] = Variable<String>(keptPersonId.value);
    }
    if (duplicatePersonId.present) {
      map['duplicate_person_id'] = Variable<String>(duplicatePersonId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MergeRecordsCompanion(')
          ..write('treeId: $treeId, ')
          ..write('seq: $seq, ')
          ..write('keptPersonId: $keptPersonId, ')
          ..write('duplicatePersonId: $duplicatePersonId, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TreesTable trees = $TreesTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $ParentLinksTable parentLinks = $ParentLinksTable(this);
  late final $UnionsTable unions = $UnionsTable(this);
  late final $ClaimsTable claims = $ClaimsTable(this);
  late final $DuplicateSuspicionsTable duplicateSuspicions =
      $DuplicateSuspicionsTable(this);
  late final $BreastfeedingLinksTable breastfeedingLinks =
      $BreastfeedingLinksTable(this);
  late final $MergeRecordsTable mergeRecords = $MergeRecordsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    trees,
    people,
    parentLinks,
    unions,
    claims,
    duplicateSuspicions,
    breastfeedingLinks,
    mergeRecords,
  ];
}

typedef $$TreesTableCreateCompanionBuilder = TreesCompanion Function({
  required String id,
  Value<String?> name,
  Value<String?> ownerId,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$TreesTableUpdateCompanionBuilder = TreesCompanion Function({
  Value<String> id,
  Value<String?> name,
  Value<String?> ownerId,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TreesTableFilterComposer extends Composer<_$AppDatabase, $TreesTable> {
  $$TreesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TreesTableOrderingComposer
    extends Composer<_$AppDatabase, $TreesTable> {
  $$TreesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TreesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TreesTable> {
  $$TreesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TreesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TreesTable,
          Tree,
          $$TreesTableFilterComposer,
          $$TreesTableOrderingComposer,
          $$TreesTableAnnotationComposer,
          $$TreesTableCreateCompanionBuilder,
          $$TreesTableUpdateCompanionBuilder,
          (Tree, BaseReferences<_$AppDatabase, $TreesTable, Tree>),
          Tree,
          PrefetchHooks Function()
        > {
  $$TreesTableTableManager(_$AppDatabase db, $TreesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TreesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TreesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TreesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TreesCompanion(
                id: id,
                name: name,
                ownerId: ownerId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> name = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TreesCompanion.insert(
                id: id,
                name: name,
                ownerId: ownerId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TreesTable, Tree>(table),
                  BaseReferences<_$AppDatabase, $TreesTable, Tree>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TreesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TreesTable,
      Tree,
      $$TreesTableFilterComposer,
      $$TreesTableOrderingComposer,
      $$TreesTableAnnotationComposer,
      $$TreesTableCreateCompanionBuilder,
      $$TreesTableUpdateCompanionBuilder,
      (Tree, BaseReferences<_$AppDatabase, $TreesTable, Tree>),
      Tree,
      PrefetchHooks Function()
    >;
typedef $$PeopleTableCreateCompanionBuilder = PeopleCompanion Function({
  required String treeId,
  required String id,
  required String displayName,
  Value<String?> sex,
  Value<String?> lifeStatus,
  Value<int?> birthYear,
  Value<int?> birthMonth,
  Value<int?> birthDay,
  Value<String?> birthCalendar,
  Value<String?> birthRaw,
  Value<bool> birthIsApproximate,
  Value<int?> deathYear,
  Value<int?> deathMonth,
  Value<int?> deathDay,
  Value<String?> deathCalendar,
  Value<String?> deathRaw,
  Value<bool> deathIsApproximate,
  Value<String?> birthPlace,
  Value<String?> deathPlace,
  Value<String?> occupation,
  Value<String?> education,
  Value<String?> residence,
  Value<String?> bio,
  Value<String?> notes,
  Value<String?> photoRef,
  Value<int> rowid,
});
typedef $$PeopleTableUpdateCompanionBuilder = PeopleCompanion Function({
  Value<String> treeId,
  Value<String> id,
  Value<String> displayName,
  Value<String?> sex,
  Value<String?> lifeStatus,
  Value<int?> birthYear,
  Value<int?> birthMonth,
  Value<int?> birthDay,
  Value<String?> birthCalendar,
  Value<String?> birthRaw,
  Value<bool> birthIsApproximate,
  Value<int?> deathYear,
  Value<int?> deathMonth,
  Value<int?> deathDay,
  Value<String?> deathCalendar,
  Value<String?> deathRaw,
  Value<bool> deathIsApproximate,
  Value<String?> birthPlace,
  Value<String?> deathPlace,
  Value<String?> occupation,
  Value<String?> education,
  Value<String?> residence,
  Value<String?> bio,
  Value<String?> notes,
  Value<String?> photoRef,
  Value<int> rowid,
});

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lifeStatus => $composableBuilder(
    column: $table.lifeStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get birthYear => $composableBuilder(
    column: $table.birthYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get birthMonth => $composableBuilder(
    column: $table.birthMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get birthDay => $composableBuilder(
    column: $table.birthDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get birthCalendar => $composableBuilder(
    column: $table.birthCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get birthRaw => $composableBuilder(
    column: $table.birthRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get birthIsApproximate => $composableBuilder(
    column: $table.birthIsApproximate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deathYear => $composableBuilder(
    column: $table.deathYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deathMonth => $composableBuilder(
    column: $table.deathMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deathDay => $composableBuilder(
    column: $table.deathDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deathCalendar => $composableBuilder(
    column: $table.deathCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deathRaw => $composableBuilder(
    column: $table.deathRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deathIsApproximate => $composableBuilder(
    column: $table.deathIsApproximate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get birthPlace => $composableBuilder(
    column: $table.birthPlace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deathPlace => $composableBuilder(
    column: $table.deathPlace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occupation => $composableBuilder(
    column: $table.occupation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get education => $composableBuilder(
    column: $table.education,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get residence => $composableBuilder(
    column: $table.residence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoRef => $composableBuilder(
    column: $table.photoRef,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lifeStatus => $composableBuilder(
    column: $table.lifeStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get birthYear => $composableBuilder(
    column: $table.birthYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get birthMonth => $composableBuilder(
    column: $table.birthMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get birthDay => $composableBuilder(
    column: $table.birthDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthCalendar => $composableBuilder(
    column: $table.birthCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthRaw => $composableBuilder(
    column: $table.birthRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get birthIsApproximate => $composableBuilder(
    column: $table.birthIsApproximate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deathYear => $composableBuilder(
    column: $table.deathYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deathMonth => $composableBuilder(
    column: $table.deathMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deathDay => $composableBuilder(
    column: $table.deathDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deathCalendar => $composableBuilder(
    column: $table.deathCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deathRaw => $composableBuilder(
    column: $table.deathRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deathIsApproximate => $composableBuilder(
    column: $table.deathIsApproximate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthPlace => $composableBuilder(
    column: $table.birthPlace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deathPlace => $composableBuilder(
    column: $table.deathPlace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occupation => $composableBuilder(
    column: $table.occupation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get education => $composableBuilder(
    column: $table.education,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get residence => $composableBuilder(
    column: $table.residence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoRef => $composableBuilder(
    column: $table.photoRef,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<String> get lifeStatus => $composableBuilder(
    column: $table.lifeStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get birthYear =>
      $composableBuilder(column: $table.birthYear, builder: (column) => column);

  GeneratedColumn<int> get birthMonth => $composableBuilder(
    column: $table.birthMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get birthDay =>
      $composableBuilder(column: $table.birthDay, builder: (column) => column);

  GeneratedColumn<String> get birthCalendar => $composableBuilder(
    column: $table.birthCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get birthRaw =>
      $composableBuilder(column: $table.birthRaw, builder: (column) => column);

  GeneratedColumn<bool> get birthIsApproximate => $composableBuilder(
    column: $table.birthIsApproximate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deathYear =>
      $composableBuilder(column: $table.deathYear, builder: (column) => column);

  GeneratedColumn<int> get deathMonth => $composableBuilder(
    column: $table.deathMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deathDay =>
      $composableBuilder(column: $table.deathDay, builder: (column) => column);

  GeneratedColumn<String> get deathCalendar => $composableBuilder(
    column: $table.deathCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deathRaw =>
      $composableBuilder(column: $table.deathRaw, builder: (column) => column);

  GeneratedColumn<bool> get deathIsApproximate => $composableBuilder(
    column: $table.deathIsApproximate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get birthPlace => $composableBuilder(
    column: $table.birthPlace,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deathPlace => $composableBuilder(
    column: $table.deathPlace,
    builder: (column) => column,
  );

  GeneratedColumn<String> get occupation => $composableBuilder(
    column: $table.occupation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get education =>
      $composableBuilder(column: $table.education, builder: (column) => column);

  GeneratedColumn<String> get residence =>
      $composableBuilder(column: $table.residence, builder: (column) => column);

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get photoRef =>
      $composableBuilder(column: $table.photoRef, builder: (column) => column);
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PeopleData,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PeopleData, BaseReferences<_$AppDatabase, $PeopleTable, PeopleData>),
          PeopleData,
          PrefetchHooks Function()
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> sex = const Value.absent(),
                Value<String?> lifeStatus = const Value.absent(),
                Value<int?> birthYear = const Value.absent(),
                Value<int?> birthMonth = const Value.absent(),
                Value<int?> birthDay = const Value.absent(),
                Value<String?> birthCalendar = const Value.absent(),
                Value<String?> birthRaw = const Value.absent(),
                Value<bool> birthIsApproximate = const Value.absent(),
                Value<int?> deathYear = const Value.absent(),
                Value<int?> deathMonth = const Value.absent(),
                Value<int?> deathDay = const Value.absent(),
                Value<String?> deathCalendar = const Value.absent(),
                Value<String?> deathRaw = const Value.absent(),
                Value<bool> deathIsApproximate = const Value.absent(),
                Value<String?> birthPlace = const Value.absent(),
                Value<String?> deathPlace = const Value.absent(),
                Value<String?> occupation = const Value.absent(),
                Value<String?> education = const Value.absent(),
                Value<String?> residence = const Value.absent(),
                Value<String?> bio = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> photoRef = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion(
                treeId: treeId,
                id: id,
                displayName: displayName,
                sex: sex,
                lifeStatus: lifeStatus,
                birthYear: birthYear,
                birthMonth: birthMonth,
                birthDay: birthDay,
                birthCalendar: birthCalendar,
                birthRaw: birthRaw,
                birthIsApproximate: birthIsApproximate,
                deathYear: deathYear,
                deathMonth: deathMonth,
                deathDay: deathDay,
                deathCalendar: deathCalendar,
                deathRaw: deathRaw,
                deathIsApproximate: deathIsApproximate,
                birthPlace: birthPlace,
                deathPlace: deathPlace,
                occupation: occupation,
                education: education,
                residence: residence,
                bio: bio,
                notes: notes,
                photoRef: photoRef,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String id,
                required String displayName,
                Value<String?> sex = const Value.absent(),
                Value<String?> lifeStatus = const Value.absent(),
                Value<int?> birthYear = const Value.absent(),
                Value<int?> birthMonth = const Value.absent(),
                Value<int?> birthDay = const Value.absent(),
                Value<String?> birthCalendar = const Value.absent(),
                Value<String?> birthRaw = const Value.absent(),
                Value<bool> birthIsApproximate = const Value.absent(),
                Value<int?> deathYear = const Value.absent(),
                Value<int?> deathMonth = const Value.absent(),
                Value<int?> deathDay = const Value.absent(),
                Value<String?> deathCalendar = const Value.absent(),
                Value<String?> deathRaw = const Value.absent(),
                Value<bool> deathIsApproximate = const Value.absent(),
                Value<String?> birthPlace = const Value.absent(),
                Value<String?> deathPlace = const Value.absent(),
                Value<String?> occupation = const Value.absent(),
                Value<String?> education = const Value.absent(),
                Value<String?> residence = const Value.absent(),
                Value<String?> bio = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> photoRef = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion.insert(
                treeId: treeId,
                id: id,
                displayName: displayName,
                sex: sex,
                lifeStatus: lifeStatus,
                birthYear: birthYear,
                birthMonth: birthMonth,
                birthDay: birthDay,
                birthCalendar: birthCalendar,
                birthRaw: birthRaw,
                birthIsApproximate: birthIsApproximate,
                deathYear: deathYear,
                deathMonth: deathMonth,
                deathDay: deathDay,
                deathCalendar: deathCalendar,
                deathRaw: deathRaw,
                deathIsApproximate: deathIsApproximate,
                birthPlace: birthPlace,
                deathPlace: deathPlace,
                occupation: occupation,
                education: education,
                residence: residence,
                bio: bio,
                notes: notes,
                photoRef: photoRef,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PeopleData>(table),
                  BaseReferences<_$AppDatabase, $PeopleTable, PeopleData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PeopleData,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PeopleData, BaseReferences<_$AppDatabase, $PeopleTable, PeopleData>),
      PeopleData,
      PrefetchHooks Function()
    >;
typedef $$ParentLinksTableCreateCompanionBuilder =
    ParentLinksCompanion Function({
      required String treeId,
      required String parentId,
      required String childId,
      required String role,
      required String type,
      required String status,
      Value<int> rowid,
    });
typedef $$ParentLinksTableUpdateCompanionBuilder =
    ParentLinksCompanion Function({
      Value<String> treeId,
      Value<String> parentId,
      Value<String> childId,
      Value<String> role,
      Value<String> type,
      Value<String> status,
      Value<int> rowid,
    });

class $$ParentLinksTableFilterComposer
    extends Composer<_$AppDatabase, $ParentLinksTable> {
  $$ParentLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childId => $composableBuilder(
    column: $table.childId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ParentLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $ParentLinksTable> {
  $$ParentLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childId => $composableBuilder(
    column: $table.childId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ParentLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $ParentLinksTable> {
  $$ParentLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get childId =>
      $composableBuilder(column: $table.childId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$ParentLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ParentLinksTable,
          ParentLink,
          $$ParentLinksTableFilterComposer,
          $$ParentLinksTableOrderingComposer,
          $$ParentLinksTableAnnotationComposer,
          $$ParentLinksTableCreateCompanionBuilder,
          $$ParentLinksTableUpdateCompanionBuilder,
          (
            ParentLink,
            BaseReferences<_$AppDatabase, $ParentLinksTable, ParentLink>,
          ),
          ParentLink,
          PrefetchHooks Function()
        > {
  $$ParentLinksTableTableManager(_$AppDatabase db, $ParentLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ParentLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ParentLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ParentLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> parentId = const Value.absent(),
                Value<String> childId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParentLinksCompanion(
                treeId: treeId,
                parentId: parentId,
                childId: childId,
                role: role,
                type: type,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String parentId,
                required String childId,
                required String role,
                required String type,
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => ParentLinksCompanion.insert(
                treeId: treeId,
                parentId: parentId,
                childId: childId,
                role: role,
                type: type,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ParentLinksTable, ParentLink>(table),
                  BaseReferences<_$AppDatabase, $ParentLinksTable, ParentLink>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ParentLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ParentLinksTable,
      ParentLink,
      $$ParentLinksTableFilterComposer,
      $$ParentLinksTableOrderingComposer,
      $$ParentLinksTableAnnotationComposer,
      $$ParentLinksTableCreateCompanionBuilder,
      $$ParentLinksTableUpdateCompanionBuilder,
      (
        ParentLink,
        BaseReferences<_$AppDatabase, $ParentLinksTable, ParentLink>,
      ),
      ParentLink,
      PrefetchHooks Function()
    >;
typedef $$UnionsTableCreateCompanionBuilder = UnionsCompanion Function({
  required String treeId,
  required String id,
  required String personAId,
  required String personBId,
  required String state,
  Value<String> consummation,
  Value<String> acknowledgedClaimIds,
  Value<int?> startYear,
  Value<int?> startMonth,
  Value<int?> startDay,
  Value<String?> startCalendar,
  Value<String?> startRaw,
  Value<int?> endYear,
  Value<int?> endMonth,
  Value<int?> endDay,
  Value<String?> endCalendar,
  Value<String?> endRaw,
  Value<int> rowid,
});
typedef $$UnionsTableUpdateCompanionBuilder = UnionsCompanion Function({
  Value<String> treeId,
  Value<String> id,
  Value<String> personAId,
  Value<String> personBId,
  Value<String> state,
  Value<String> consummation,
  Value<String> acknowledgedClaimIds,
  Value<int?> startYear,
  Value<int?> startMonth,
  Value<int?> startDay,
  Value<String?> startCalendar,
  Value<String?> startRaw,
  Value<int?> endYear,
  Value<int?> endMonth,
  Value<int?> endDay,
  Value<String?> endCalendar,
  Value<String?> endRaw,
  Value<int> rowid,
});

class $$UnionsTableFilterComposer
    extends Composer<_$AppDatabase, $UnionsTable> {
  $$UnionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personAId => $composableBuilder(
    column: $table.personAId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personBId => $composableBuilder(
    column: $table.personBId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get consummation => $composableBuilder(
    column: $table.consummation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acknowledgedClaimIds => $composableBuilder(
    column: $table.acknowledgedClaimIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startYear => $composableBuilder(
    column: $table.startYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMonth => $composableBuilder(
    column: $table.startMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startCalendar => $composableBuilder(
    column: $table.startCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startRaw => $composableBuilder(
    column: $table.startRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endYear => $composableBuilder(
    column: $table.endYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMonth => $composableBuilder(
    column: $table.endMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endDay => $composableBuilder(
    column: $table.endDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endCalendar => $composableBuilder(
    column: $table.endCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endRaw => $composableBuilder(
    column: $table.endRaw,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnionsTableOrderingComposer
    extends Composer<_$AppDatabase, $UnionsTable> {
  $$UnionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personAId => $composableBuilder(
    column: $table.personAId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personBId => $composableBuilder(
    column: $table.personBId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get consummation => $composableBuilder(
    column: $table.consummation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acknowledgedClaimIds => $composableBuilder(
    column: $table.acknowledgedClaimIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startYear => $composableBuilder(
    column: $table.startYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMonth => $composableBuilder(
    column: $table.startMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startCalendar => $composableBuilder(
    column: $table.startCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startRaw => $composableBuilder(
    column: $table.startRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endYear => $composableBuilder(
    column: $table.endYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMonth => $composableBuilder(
    column: $table.endMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endDay => $composableBuilder(
    column: $table.endDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endCalendar => $composableBuilder(
    column: $table.endCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endRaw => $composableBuilder(
    column: $table.endRaw,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UnionsTable> {
  $$UnionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get personAId =>
      $composableBuilder(column: $table.personAId, builder: (column) => column);

  GeneratedColumn<String> get personBId =>
      $composableBuilder(column: $table.personBId, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get consummation => $composableBuilder(
    column: $table.consummation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acknowledgedClaimIds => $composableBuilder(
    column: $table.acknowledgedClaimIds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startYear =>
      $composableBuilder(column: $table.startYear, builder: (column) => column);

  GeneratedColumn<int> get startMonth => $composableBuilder(
    column: $table.startMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startDay =>
      $composableBuilder(column: $table.startDay, builder: (column) => column);

  GeneratedColumn<String> get startCalendar => $composableBuilder(
    column: $table.startCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get startRaw =>
      $composableBuilder(column: $table.startRaw, builder: (column) => column);

  GeneratedColumn<int> get endYear =>
      $composableBuilder(column: $table.endYear, builder: (column) => column);

  GeneratedColumn<int> get endMonth =>
      $composableBuilder(column: $table.endMonth, builder: (column) => column);

  GeneratedColumn<int> get endDay =>
      $composableBuilder(column: $table.endDay, builder: (column) => column);

  GeneratedColumn<String> get endCalendar => $composableBuilder(
    column: $table.endCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endRaw =>
      $composableBuilder(column: $table.endRaw, builder: (column) => column);
}

class $$UnionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UnionsTable,
          Union,
          $$UnionsTableFilterComposer,
          $$UnionsTableOrderingComposer,
          $$UnionsTableAnnotationComposer,
          $$UnionsTableCreateCompanionBuilder,
          $$UnionsTableUpdateCompanionBuilder,
          (Union, BaseReferences<_$AppDatabase, $UnionsTable, Union>),
          Union,
          PrefetchHooks Function()
        > {
  $$UnionsTableTableManager(_$AppDatabase db, $UnionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> personAId = const Value.absent(),
                Value<String> personBId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> consummation = const Value.absent(),
                Value<String> acknowledgedClaimIds = const Value.absent(),
                Value<int?> startYear = const Value.absent(),
                Value<int?> startMonth = const Value.absent(),
                Value<int?> startDay = const Value.absent(),
                Value<String?> startCalendar = const Value.absent(),
                Value<String?> startRaw = const Value.absent(),
                Value<int?> endYear = const Value.absent(),
                Value<int?> endMonth = const Value.absent(),
                Value<int?> endDay = const Value.absent(),
                Value<String?> endCalendar = const Value.absent(),
                Value<String?> endRaw = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnionsCompanion(
                treeId: treeId,
                id: id,
                personAId: personAId,
                personBId: personBId,
                state: state,
                consummation: consummation,
                acknowledgedClaimIds: acknowledgedClaimIds,
                startYear: startYear,
                startMonth: startMonth,
                startDay: startDay,
                startCalendar: startCalendar,
                startRaw: startRaw,
                endYear: endYear,
                endMonth: endMonth,
                endDay: endDay,
                endCalendar: endCalendar,
                endRaw: endRaw,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String id,
                required String personAId,
                required String personBId,
                required String state,
                Value<String> consummation = const Value.absent(),
                Value<String> acknowledgedClaimIds = const Value.absent(),
                Value<int?> startYear = const Value.absent(),
                Value<int?> startMonth = const Value.absent(),
                Value<int?> startDay = const Value.absent(),
                Value<String?> startCalendar = const Value.absent(),
                Value<String?> startRaw = const Value.absent(),
                Value<int?> endYear = const Value.absent(),
                Value<int?> endMonth = const Value.absent(),
                Value<int?> endDay = const Value.absent(),
                Value<String?> endCalendar = const Value.absent(),
                Value<String?> endRaw = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnionsCompanion.insert(
                treeId: treeId,
                id: id,
                personAId: personAId,
                personBId: personBId,
                state: state,
                consummation: consummation,
                acknowledgedClaimIds: acknowledgedClaimIds,
                startYear: startYear,
                startMonth: startMonth,
                startDay: startDay,
                startCalendar: startCalendar,
                startRaw: startRaw,
                endYear: endYear,
                endMonth: endMonth,
                endDay: endDay,
                endCalendar: endCalendar,
                endRaw: endRaw,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnionsTable, Union>(table),
                  BaseReferences<_$AppDatabase, $UnionsTable, Union>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UnionsTable,
      Union,
      $$UnionsTableFilterComposer,
      $$UnionsTableOrderingComposer,
      $$UnionsTableAnnotationComposer,
      $$UnionsTableCreateCompanionBuilder,
      $$UnionsTableUpdateCompanionBuilder,
      (Union, BaseReferences<_$AppDatabase, $UnionsTable, Union>),
      Union,
      PrefetchHooks Function()
    >;
typedef $$ClaimsTableCreateCompanionBuilder = ClaimsCompanion Function({
  required String treeId,
  required String id,
  required String subjectId,
  required String relativeId,
  required String relation,
  required String source,
  required String status,
  Value<int> rowid,
});
typedef $$ClaimsTableUpdateCompanionBuilder = ClaimsCompanion Function({
  Value<String> treeId,
  Value<String> id,
  Value<String> subjectId,
  Value<String> relativeId,
  Value<String> relation,
  Value<String> source,
  Value<String> status,
  Value<int> rowid,
});

class $$ClaimsTableFilterComposer
    extends Composer<_$AppDatabase, $ClaimsTable> {
  $$ClaimsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativeId => $composableBuilder(
    column: $table.relativeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relation => $composableBuilder(
    column: $table.relation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClaimsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClaimsTable> {
  $$ClaimsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativeId => $composableBuilder(
    column: $table.relativeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relation => $composableBuilder(
    column: $table.relation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClaimsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClaimsTable> {
  $$ClaimsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get relativeId => $composableBuilder(
    column: $table.relativeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get relation =>
      $composableBuilder(column: $table.relation, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$ClaimsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClaimsTable,
          Claim,
          $$ClaimsTableFilterComposer,
          $$ClaimsTableOrderingComposer,
          $$ClaimsTableAnnotationComposer,
          $$ClaimsTableCreateCompanionBuilder,
          $$ClaimsTableUpdateCompanionBuilder,
          (Claim, BaseReferences<_$AppDatabase, $ClaimsTable, Claim>),
          Claim,
          PrefetchHooks Function()
        > {
  $$ClaimsTableTableManager(_$AppDatabase db, $ClaimsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClaimsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClaimsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClaimsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String> relativeId = const Value.absent(),
                Value<String> relation = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClaimsCompanion(
                treeId: treeId,
                id: id,
                subjectId: subjectId,
                relativeId: relativeId,
                relation: relation,
                source: source,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String id,
                required String subjectId,
                required String relativeId,
                required String relation,
                required String source,
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => ClaimsCompanion.insert(
                treeId: treeId,
                id: id,
                subjectId: subjectId,
                relativeId: relativeId,
                relation: relation,
                source: source,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClaimsTable, Claim>(table),
                  BaseReferences<_$AppDatabase, $ClaimsTable, Claim>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClaimsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClaimsTable,
      Claim,
      $$ClaimsTableFilterComposer,
      $$ClaimsTableOrderingComposer,
      $$ClaimsTableAnnotationComposer,
      $$ClaimsTableCreateCompanionBuilder,
      $$ClaimsTableUpdateCompanionBuilder,
      (Claim, BaseReferences<_$AppDatabase, $ClaimsTable, Claim>),
      Claim,
      PrefetchHooks Function()
    >;
typedef $$DuplicateSuspicionsTableCreateCompanionBuilder =
    DuplicateSuspicionsCompanion Function({
      required String treeId,
      required String id,
      required String firstPersonId,
      required String secondPersonId,
      required String source,
      Value<int> rowid,
    });
typedef $$DuplicateSuspicionsTableUpdateCompanionBuilder =
    DuplicateSuspicionsCompanion Function({
      Value<String> treeId,
      Value<String> id,
      Value<String> firstPersonId,
      Value<String> secondPersonId,
      Value<String> source,
      Value<int> rowid,
    });

class $$DuplicateSuspicionsTableFilterComposer
    extends Composer<_$AppDatabase, $DuplicateSuspicionsTable> {
  $$DuplicateSuspicionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firstPersonId => $composableBuilder(
    column: $table.firstPersonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secondPersonId => $composableBuilder(
    column: $table.secondPersonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DuplicateSuspicionsTableOrderingComposer
    extends Composer<_$AppDatabase, $DuplicateSuspicionsTable> {
  $$DuplicateSuspicionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firstPersonId => $composableBuilder(
    column: $table.firstPersonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secondPersonId => $composableBuilder(
    column: $table.secondPersonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DuplicateSuspicionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DuplicateSuspicionsTable> {
  $$DuplicateSuspicionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get firstPersonId => $composableBuilder(
    column: $table.firstPersonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get secondPersonId => $composableBuilder(
    column: $table.secondPersonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$DuplicateSuspicionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DuplicateSuspicionsTable,
          DuplicateSuspicion,
          $$DuplicateSuspicionsTableFilterComposer,
          $$DuplicateSuspicionsTableOrderingComposer,
          $$DuplicateSuspicionsTableAnnotationComposer,
          $$DuplicateSuspicionsTableCreateCompanionBuilder,
          $$DuplicateSuspicionsTableUpdateCompanionBuilder,
          (
            DuplicateSuspicion,
            BaseReferences<
              _$AppDatabase,
              $DuplicateSuspicionsTable,
              DuplicateSuspicion
            >,
          ),
          DuplicateSuspicion,
          PrefetchHooks Function()
        > {
  $$DuplicateSuspicionsTableTableManager(
    _$AppDatabase db,
    $DuplicateSuspicionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DuplicateSuspicionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DuplicateSuspicionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DuplicateSuspicionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> firstPersonId = const Value.absent(),
                Value<String> secondPersonId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DuplicateSuspicionsCompanion(
                treeId: treeId,
                id: id,
                firstPersonId: firstPersonId,
                secondPersonId: secondPersonId,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String id,
                required String firstPersonId,
                required String secondPersonId,
                required String source,
                Value<int> rowid = const Value.absent(),
              }) => DuplicateSuspicionsCompanion.insert(
                treeId: treeId,
                id: id,
                firstPersonId: firstPersonId,
                secondPersonId: secondPersonId,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DuplicateSuspicionsTable, DuplicateSuspicion>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $DuplicateSuspicionsTable,
                    DuplicateSuspicion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DuplicateSuspicionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DuplicateSuspicionsTable,
      DuplicateSuspicion,
      $$DuplicateSuspicionsTableFilterComposer,
      $$DuplicateSuspicionsTableOrderingComposer,
      $$DuplicateSuspicionsTableAnnotationComposer,
      $$DuplicateSuspicionsTableCreateCompanionBuilder,
      $$DuplicateSuspicionsTableUpdateCompanionBuilder,
      (
        DuplicateSuspicion,
        BaseReferences<
          _$AppDatabase,
          $DuplicateSuspicionsTable,
          DuplicateSuspicion
        >,
      ),
      DuplicateSuspicion,
      PrefetchHooks Function()
    >;
typedef $$BreastfeedingLinksTableCreateCompanionBuilder =
    BreastfeedingLinksCompanion Function({
      required String treeId,
      required String childId,
      required String wetNurseId,
      Value<String?> wetNurseHusbandId,
      Value<int> rowid,
    });
typedef $$BreastfeedingLinksTableUpdateCompanionBuilder =
    BreastfeedingLinksCompanion Function({
      Value<String> treeId,
      Value<String> childId,
      Value<String> wetNurseId,
      Value<String?> wetNurseHusbandId,
      Value<int> rowid,
    });

class $$BreastfeedingLinksTableFilterComposer
    extends Composer<_$AppDatabase, $BreastfeedingLinksTable> {
  $$BreastfeedingLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childId => $composableBuilder(
    column: $table.childId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wetNurseId => $composableBuilder(
    column: $table.wetNurseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wetNurseHusbandId => $composableBuilder(
    column: $table.wetNurseHusbandId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BreastfeedingLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $BreastfeedingLinksTable> {
  $$BreastfeedingLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childId => $composableBuilder(
    column: $table.childId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wetNurseId => $composableBuilder(
    column: $table.wetNurseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wetNurseHusbandId => $composableBuilder(
    column: $table.wetNurseHusbandId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BreastfeedingLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BreastfeedingLinksTable> {
  $$BreastfeedingLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<String> get childId =>
      $composableBuilder(column: $table.childId, builder: (column) => column);

  GeneratedColumn<String> get wetNurseId => $composableBuilder(
    column: $table.wetNurseId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get wetNurseHusbandId => $composableBuilder(
    column: $table.wetNurseHusbandId,
    builder: (column) => column,
  );
}

class $$BreastfeedingLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BreastfeedingLinksTable,
          BreastfeedingLink,
          $$BreastfeedingLinksTableFilterComposer,
          $$BreastfeedingLinksTableOrderingComposer,
          $$BreastfeedingLinksTableAnnotationComposer,
          $$BreastfeedingLinksTableCreateCompanionBuilder,
          $$BreastfeedingLinksTableUpdateCompanionBuilder,
          (
            BreastfeedingLink,
            BaseReferences<
              _$AppDatabase,
              $BreastfeedingLinksTable,
              BreastfeedingLink
            >,
          ),
          BreastfeedingLink,
          PrefetchHooks Function()
        > {
  $$BreastfeedingLinksTableTableManager(
    _$AppDatabase db,
    $BreastfeedingLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BreastfeedingLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BreastfeedingLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BreastfeedingLinksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<String> childId = const Value.absent(),
                Value<String> wetNurseId = const Value.absent(),
                Value<String?> wetNurseHusbandId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BreastfeedingLinksCompanion(
                treeId: treeId,
                childId: childId,
                wetNurseId: wetNurseId,
                wetNurseHusbandId: wetNurseHusbandId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required String childId,
                required String wetNurseId,
                Value<String?> wetNurseHusbandId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BreastfeedingLinksCompanion.insert(
                treeId: treeId,
                childId: childId,
                wetNurseId: wetNurseId,
                wetNurseHusbandId: wetNurseHusbandId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BreastfeedingLinksTable, BreastfeedingLink>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $BreastfeedingLinksTable,
                    BreastfeedingLink
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BreastfeedingLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BreastfeedingLinksTable,
      BreastfeedingLink,
      $$BreastfeedingLinksTableFilterComposer,
      $$BreastfeedingLinksTableOrderingComposer,
      $$BreastfeedingLinksTableAnnotationComposer,
      $$BreastfeedingLinksTableCreateCompanionBuilder,
      $$BreastfeedingLinksTableUpdateCompanionBuilder,
      (
        BreastfeedingLink,
        BaseReferences<
          _$AppDatabase,
          $BreastfeedingLinksTable,
          BreastfeedingLink
        >,
      ),
      BreastfeedingLink,
      PrefetchHooks Function()
    >;
typedef $$MergeRecordsTableCreateCompanionBuilder =
    MergeRecordsCompanion Function({
      required String treeId,
      required int seq,
      required String keptPersonId,
      required String duplicatePersonId,
      required String payload,
      Value<int> rowid,
    });
typedef $$MergeRecordsTableUpdateCompanionBuilder =
    MergeRecordsCompanion Function({
      Value<String> treeId,
      Value<int> seq,
      Value<String> keptPersonId,
      Value<String> duplicatePersonId,
      Value<String> payload,
      Value<int> rowid,
    });

class $$MergeRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $MergeRecordsTable> {
  $$MergeRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keptPersonId => $composableBuilder(
    column: $table.keptPersonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get duplicatePersonId => $composableBuilder(
    column: $table.duplicatePersonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MergeRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $MergeRecordsTable> {
  $$MergeRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get treeId => $composableBuilder(
    column: $table.treeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keptPersonId => $composableBuilder(
    column: $table.keptPersonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get duplicatePersonId => $composableBuilder(
    column: $table.duplicatePersonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MergeRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MergeRecordsTable> {
  $$MergeRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get treeId =>
      $composableBuilder(column: $table.treeId, builder: (column) => column);

  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get keptPersonId => $composableBuilder(
    column: $table.keptPersonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get duplicatePersonId => $composableBuilder(
    column: $table.duplicatePersonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$MergeRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MergeRecordsTable,
          MergeRecord,
          $$MergeRecordsTableFilterComposer,
          $$MergeRecordsTableOrderingComposer,
          $$MergeRecordsTableAnnotationComposer,
          $$MergeRecordsTableCreateCompanionBuilder,
          $$MergeRecordsTableUpdateCompanionBuilder,
          (
            MergeRecord,
            BaseReferences<_$AppDatabase, $MergeRecordsTable, MergeRecord>,
          ),
          MergeRecord,
          PrefetchHooks Function()
        > {
  $$MergeRecordsTableTableManager(_$AppDatabase db, $MergeRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MergeRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MergeRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MergeRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> treeId = const Value.absent(),
                Value<int> seq = const Value.absent(),
                Value<String> keptPersonId = const Value.absent(),
                Value<String> duplicatePersonId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MergeRecordsCompanion(
                treeId: treeId,
                seq: seq,
                keptPersonId: keptPersonId,
                duplicatePersonId: duplicatePersonId,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String treeId,
                required int seq,
                required String keptPersonId,
                required String duplicatePersonId,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => MergeRecordsCompanion.insert(
                treeId: treeId,
                seq: seq,
                keptPersonId: keptPersonId,
                duplicatePersonId: duplicatePersonId,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MergeRecordsTable, MergeRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MergeRecordsTable,
                    MergeRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MergeRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MergeRecordsTable,
      MergeRecord,
      $$MergeRecordsTableFilterComposer,
      $$MergeRecordsTableOrderingComposer,
      $$MergeRecordsTableAnnotationComposer,
      $$MergeRecordsTableCreateCompanionBuilder,
      $$MergeRecordsTableUpdateCompanionBuilder,
      (
        MergeRecord,
        BaseReferences<_$AppDatabase, $MergeRecordsTable, MergeRecord>,
      ),
      MergeRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TreesTableTableManager get trees =>
      $$TreesTableTableManager(_db, _db.trees);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$ParentLinksTableTableManager get parentLinks =>
      $$ParentLinksTableTableManager(_db, _db.parentLinks);
  $$UnionsTableTableManager get unions =>
      $$UnionsTableTableManager(_db, _db.unions);
  $$ClaimsTableTableManager get claims =>
      $$ClaimsTableTableManager(_db, _db.claims);
  $$DuplicateSuspicionsTableTableManager get duplicateSuspicions =>
      $$DuplicateSuspicionsTableTableManager(_db, _db.duplicateSuspicions);
  $$BreastfeedingLinksTableTableManager get breastfeedingLinks =>
      $$BreastfeedingLinksTableTableManager(_db, _db.breastfeedingLinks);
  $$MergeRecordsTableTableManager get mergeRecords =>
      $$MergeRecordsTableTableManager(_db, _db.mergeRecords);
}
