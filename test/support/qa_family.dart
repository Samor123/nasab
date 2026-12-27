import 'dart:convert';
import 'dart:io';

/// Version tag of the synthetic fixture format in `qa/family.json`.
const String qaFamilyFormat = 'nasab-synthetic-test-1';

/// Column order fixed by the test contract for `qa/family.json`.
const List<String> qaPeopleColumns = <String>['id', 'name', 'sex'];
const List<String> qaParentsColumns = <String>['child', 'father', 'mother'];
const List<String> qaUnionsColumns = <String>['personA', 'personB', 'state'];
const List<String> qaExpectColumns = <String>[
  'center',
  'target',
  'requiredMeanings',
];

/// Allowed non-null sex codes. `null` remains unknown and is never guessed.
const Set<String> qaSexCodes = <String>{'M', 'F'};

/// Meaning codes are stable machine identifiers independent of UI wording.
final RegExp qaMeaningCodePattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// Raised when the synthetic fixture violates the test contract.
class QaFamilyFormatException implements Exception {
  QaFamilyFormatException(this.message);

  final String message;

  @override
  String toString() => 'QaFamilyFormatException: $message';
}

/// One synthetic person. [id] is local to the containing [QaFamilyTree].
class QaPerson {
  const QaPerson({required this.id, required this.name, required this.sex});

  final String id;
  final String name;

  /// `M`, `F`, or `null` when unknown.
  final String? sex;
}

/// A parenthood row. [fatherId] and [motherId] are optional and never imply
/// a marriage between the parents.
class QaParentLink {
  const QaParentLink({
    required this.childId,
    required this.fatherId,
    required this.motherId,
  });

  final String childId;
  final String? fatherId;
  final String? motherId;
}

/// An explicit union record. Only these records represent marriages.
class QaUnion {
  const QaUnion({
    required this.personAId,
    required this.personBId,
    required this.state,
  });

  final String personAId;
  final String personBId;
  final String state;
}

/// One required meaning expectation for a center/target pair in a tree.
class QaExpectation {
  const QaExpectation({
    required this.centerId,
    required this.targetId,
    required this.requiredMeanings,
  });

  final String centerId;
  final String targetId;
  final List<String> requiredMeanings;
}

/// One synthetic family tree with its own identifier scope.
///
/// The same identifier (for example `p1`) may exist in another tree and refers
/// to a different person there. Lookups never cross this tree's boundary.
class QaFamilyTree {
  QaFamilyTree({
    required this.id,
    required List<QaPerson> people,
    required List<QaParentLink> parents,
    required List<QaUnion> unions,
    required List<QaExpectation> expectations,
  }) : people = List<QaPerson>.unmodifiable(people),
       parents = List<QaParentLink>.unmodifiable(parents),
       unions = List<QaUnion>.unmodifiable(unions),
       expectations = List<QaExpectation>.unmodifiable(expectations),
       _peopleById = Map<String, QaPerson>.unmodifiable(<String, QaPerson>{
         for (final QaPerson person in people) person.id: person,
       });

  final String id;
  final List<QaPerson> people;
  final List<QaParentLink> parents;
  final List<QaUnion> unions;
  final List<QaExpectation> expectations;
  final Map<String, QaPerson> _peopleById;

  /// Returns the person with [personId] inside this tree only, or `null`.
  QaPerson? personById(String personId) => _peopleById[personId];

  bool hasPerson(String personId) => _peopleById.containsKey(personId);

  /// Whether an explicit union record exists between the two local ids.
  bool hasUnionBetween(String firstId, String secondId) {
    for (final QaUnion union in unions) {
      final bool direct =
          union.personAId == firstId && union.personBId == secondId;
      final bool reversed =
          union.personAId == secondId && union.personBId == firstId;
      if (direct || reversed) {
        return true;
      }
    }
    return false;
  }
}

/// Parsed `qa/family.json` dataset. Trees are kept separate and immutable.
class QaFamilyDataset {
  QaFamilyDataset({
    required this.format,
    required this.columns,
    required List<QaFamilyTree> trees,
  }) : trees = List<QaFamilyTree>.unmodifiable(trees),
       _treesById = <String, QaFamilyTree>{
         for (final QaFamilyTree tree in trees) tree.id: tree,
       };

  final String format;
  final Map<String, List<String>> columns;
  final List<QaFamilyTree> trees;
  final Map<String, QaFamilyTree> _treesById;

  QaFamilyTree? treeById(String treeId) => _treesById[treeId];

  int get totalExpectations => trees.fold<int>(
    0,
    (int total, QaFamilyTree tree) => total + tree.expectations.length,
  );

  /// Loads and validates the fixture from [path] (relative to the package
  /// root by default).
  static QaFamilyDataset load({String path = 'qa/family.json'}) {
    final File file = File(path);
    if (!file.existsSync()) {
      throw QaFamilyFormatException('Fixture file not found: $path');
    }
    return parseJson(file.readAsStringSync());
  }

  /// Parses and validates raw JSON text.
  static QaFamilyDataset parseJson(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw QaFamilyFormatException('Invalid JSON: ${error.message}');
    }
    return parse(decoded);
  }

  /// Parses and validates an already decoded JSON value.
  static QaFamilyDataset parse(Object? value) {
    final Map<String, Object?> root = _asMap(value, r'$');
    _requireExactKeys(root, const <String>{'format', 'columns', 'trees'}, r'$');

    final String format = _asString(root['format'], r'$.format');
    if (format != qaFamilyFormat) {
      throw QaFamilyFormatException(
        r'$.format: expected '
        "'$qaFamilyFormat' but found '$format'",
      );
    }

    final Map<String, List<String>> columns = _parseColumns(root['columns']);
    final List<Object?> rawTrees = _asList(root['trees'], r'$.trees');
    if (rawTrees.isEmpty) {
      throw QaFamilyFormatException(r'$.trees: at least one tree is required');
    }

    final List<QaFamilyTree> trees = <QaFamilyTree>[];
    final Set<String> treeIds = <String>{};
    for (int index = 0; index < rawTrees.length; index++) {
      final String path =
          r'$.trees['
          '$index]';
      final QaFamilyTree tree = _parseTree(rawTrees[index], path);
      if (!treeIds.add(tree.id)) {
        throw QaFamilyFormatException(
          '$path.id: duplicate tree id "${tree.id}"',
        );
      }
      trees.add(tree);
    }

    return QaFamilyDataset(
      format: format,
      columns: Map<String, List<String>>.unmodifiable(columns),
      trees: trees,
    );
  }

  static Map<String, List<String>> _parseColumns(Object? value) {
    final Map<String, Object?> map = _asMap(value, r'$.columns');
    _requireExactKeys(map, const <String>{
      'people',
      'parents',
      'unions',
      'expect',
    }, r'$.columns');
    final Map<String, List<String>> expected = <String, List<String>>{
      'people': qaPeopleColumns,
      'parents': qaParentsColumns,
      'unions': qaUnionsColumns,
      'expect': qaExpectColumns,
    };
    final Map<String, List<String>> result = <String, List<String>>{};
    for (final MapEntry<String, List<String>> entry in expected.entries) {
      final String path = r'$.columns.' + entry.key;
      final List<String> actual = _asStringList(map[entry.key], path);
      if (!_listEquals(actual, entry.value)) {
        throw QaFamilyFormatException(
          '$path: expected ${entry.value} but found $actual',
        );
      }
      result[entry.key] = List<String>.unmodifiable(actual);
    }
    return result;
  }

  static QaFamilyTree _parseTree(Object? value, String path) {
    final Map<String, Object?> map = _asMap(value, path);
    _requireExactKeys(map, const <String>{
      'id',
      'people',
      'parents',
      'unions',
      'expect',
    }, path);
    final String treeId = _asString(map['id'], '$path.id');
    if (treeId.isEmpty) {
      throw QaFamilyFormatException('$path.id: must not be empty');
    }

    final List<Object?> rawPeople = _asList(map['people'], '$path.people');
    final List<QaPerson> people = <QaPerson>[];
    final Map<String, QaPerson> peopleById = <String, QaPerson>{};
    for (int index = 0; index < rawPeople.length; index++) {
      final String rowPath = '$path.people[$index]';
      final List<Object?> row = _asList(rawPeople[index], rowPath);
      _requireLength(row, qaPeopleColumns.length, rowPath);
      final String id = _asString(row[0], '$rowPath.id');
      if (id.isEmpty) {
        throw QaFamilyFormatException('$rowPath.id: must not be empty');
      }
      if (peopleById.containsKey(id)) {
        throw QaFamilyFormatException(
          '$rowPath.id: duplicate person id "$id" in tree "$treeId"',
        );
      }
      final String name = _asString(row[1], '$rowPath.name');
      if (name.trim().isEmpty) {
        throw QaFamilyFormatException('$rowPath.name: must not be empty');
      }
      final Object? rawSex = row[2];
      final String? sex;
      if (rawSex == null) {
        sex = null;
      } else if (rawSex is String && qaSexCodes.contains(rawSex)) {
        sex = rawSex;
      } else {
        throw QaFamilyFormatException(
          '$rowPath.sex: expected M, F, or null but found $rawSex',
        );
      }
      final QaPerson person = QaPerson(id: id, name: name, sex: sex);
      people.add(person);
      peopleById[id] = person;
    }
    if (people.isEmpty) {
      throw QaFamilyFormatException('$path.people: must not be empty');
    }

    String requireLocalPerson(Object? rawId, String referencePath) {
      final String personId = _asString(rawId, referencePath);
      if (!peopleById.containsKey(personId)) {
        throw QaFamilyFormatException(
          '$referencePath: unknown person "$personId" in tree "$treeId"',
        );
      }
      return personId;
    }

    final List<Object?> rawParents = _asList(map['parents'], '$path.parents');
    final List<QaParentLink> parents = <QaParentLink>[];
    for (int index = 0; index < rawParents.length; index++) {
      final String rowPath = '$path.parents[$index]';
      final List<Object?> row = _asList(rawParents[index], rowPath);
      _requireLength(row, qaParentsColumns.length, rowPath);
      final String childId = requireLocalPerson(row[0], '$rowPath.child');
      final String? fatherId = row[1] == null
          ? null
          : requireLocalPerson(row[1], '$rowPath.father');
      final String? motherId = row[2] == null
          ? null
          : requireLocalPerson(row[2], '$rowPath.mother');
      if (fatherId == null && motherId == null) {
        throw QaFamilyFormatException(
          '$rowPath: a parent row needs a father, a mother, or both',
        );
      }
      if (childId == fatherId || childId == motherId) {
        throw QaFamilyFormatException(
          '$rowPath: a person cannot be their own parent',
        );
      }
      if (fatherId != null && fatherId == motherId) {
        throw QaFamilyFormatException(
          '$rowPath: father and mother must be different people',
        );
      }
      parents.add(
        QaParentLink(childId: childId, fatherId: fatherId, motherId: motherId),
      );
    }

    final List<Object?> rawUnions = _asList(map['unions'], '$path.unions');
    final List<QaUnion> unions = <QaUnion>[];
    for (int index = 0; index < rawUnions.length; index++) {
      final String rowPath = '$path.unions[$index]';
      final List<Object?> row = _asList(rawUnions[index], rowPath);
      _requireLength(row, qaUnionsColumns.length, rowPath);
      final String personAId = requireLocalPerson(row[0], '$rowPath.personA');
      final String personBId = requireLocalPerson(row[1], '$rowPath.personB');
      if (personAId == personBId) {
        throw QaFamilyFormatException(
          '$rowPath: a union needs two different people',
        );
      }
      final String state = _asString(row[2], '$rowPath.state');
      if (state.trim().isEmpty) {
        throw QaFamilyFormatException('$rowPath.state: must not be empty');
      }
      unions.add(
        QaUnion(personAId: personAId, personBId: personBId, state: state),
      );
    }

    final List<Object?> rawExpect = _asList(map['expect'], '$path.expect');
    final List<QaExpectation> expectations = <QaExpectation>[];
    for (int index = 0; index < rawExpect.length; index++) {
      final String rowPath = '$path.expect[$index]';
      final List<Object?> row = _asList(rawExpect[index], rowPath);
      _requireLength(row, qaExpectColumns.length, rowPath);
      final String centerId = requireLocalPerson(row[0], '$rowPath.center');
      final String targetId = requireLocalPerson(row[1], '$rowPath.target');
      final List<Object?> rawMeanings = _asList(
        row[2],
        '$rowPath.requiredMeanings',
      );
      if (rawMeanings.isEmpty) {
        throw QaFamilyFormatException(
          '$rowPath.requiredMeanings: must not be empty',
        );
      }
      final List<String> meanings = <String>[];
      final Set<String> seenMeanings = <String>{};
      for (
        int meaningIndex = 0;
        meaningIndex < rawMeanings.length;
        meaningIndex++
      ) {
        final String meaningPath = '$rowPath.requiredMeanings[$meaningIndex]';
        final String meaning = _asString(
          rawMeanings[meaningIndex],
          meaningPath,
        );
        if (!qaMeaningCodePattern.hasMatch(meaning)) {
          throw QaFamilyFormatException(
            '$meaningPath: invalid meaning code "$meaning"',
          );
        }
        if (!seenMeanings.add(meaning)) {
          throw QaFamilyFormatException(
            '$meaningPath: duplicate meaning code "$meaning"',
          );
        }
        meanings.add(meaning);
      }
      expectations.add(
        QaExpectation(
          centerId: centerId,
          targetId: targetId,
          requiredMeanings: List<String>.unmodifiable(meanings),
        ),
      );
    }

    return QaFamilyTree(
      id: treeId,
      people: people,
      parents: parents,
      unions: unions,
      expectations: expectations,
    );
  }

  static Map<String, Object?> _asMap(Object? value, String path) {
    if (value is Map) {
      final Map<String, Object?> converted = <String, Object?>{};
      for (final MapEntry<Object?, Object?> entry in value.entries) {
        if (entry.key is! String) {
          throw QaFamilyFormatException('$path: object key must be a string');
        }
        converted[entry.key! as String] = entry.value;
      }
      return converted;
    }
    throw QaFamilyFormatException('$path: expected a JSON object');
  }

  static List<Object?> _asList(Object? value, String path) {
    if (value is List) {
      return List<Object?>.from(value);
    }
    throw QaFamilyFormatException('$path: expected a JSON array');
  }

  static String _asString(Object? value, String path) {
    if (value is String) {
      return value;
    }
    throw QaFamilyFormatException('$path: expected a string');
  }

  static List<String> _asStringList(Object? value, String path) {
    final List<Object?> raw = _asList(value, path);
    final List<String> result = <String>[];
    for (int index = 0; index < raw.length; index++) {
      result.add(_asString(raw[index], '$path[$index]'));
    }
    return result;
  }

  static void _requireExactKeys(
    Map<String, Object?> map,
    Set<String> expected,
    String path,
  ) {
    final Set<String> actual = map.keys.toSet();
    final Set<String> missing = expected.difference(actual);
    final Set<String> extra = actual.difference(expected);
    if (missing.isNotEmpty || extra.isNotEmpty) {
      throw QaFamilyFormatException(
        '$path: keys mismatch; missing=${missing.toList()..sort()}, '
        'extra=${extra.toList()..sort()}',
      );
    }
  }

  static void _requireLength(List<Object?> row, int length, String path) {
    if (row.length != length) {
      throw QaFamilyFormatException(
        '$path: expected $length columns but found ${row.length}',
      );
    }
  }

  static bool _listEquals(List<String> first, List<String> second) {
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
}
