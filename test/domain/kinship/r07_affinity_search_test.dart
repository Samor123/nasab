import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

import '../../support/kinship_builders.dart';

void main() {
  group('R07 general affinity', () {
    test('wifesFather / daughtersHusband round trip', () {
      final tree = testTree(
        people: <Person>[
          testPerson('c', sex: PersonSex.male),
          testPerson('w', sex: PersonSex.female),
          testPerson('f', sex: PersonSex.male),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'c', 'w', state: UnionState.current),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'w')],
      );
      final engine = KinshipEngine(tree);
      final r = engine.resolve(
        centerId: PersonId('c'),
        targetId: PersonId('f'),
      );
      expect(r.meanings.map((m) => m.code), contains(RelationCode.wifesFather));
      final r2 = engine.resolve(
        centerId: PersonId('f'),
        targetId: PersonId('c'),
      );
      expect(
        r2.meanings.map((m) => m.code),
        contains(RelationCode.daughtersHusband),
      );
    });

    test('fathersWife / stepson round trip', () {
      final tree = testTree(
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('c', sex: PersonSex.male),
          testPerson('p', sex: PersonSex.female),
          testPerson('s', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'c'), motherLink('p', 's')],
        unions: <UnionPeriod>[
          testUnion('u', 'f', 'p', state: UnionState.current),
        ],
      );
      final engine = KinshipEngine(tree);
      // center c -> target p : fathersWife
      final r = engine.resolve(
        centerId: PersonId('c'),
        targetId: PersonId('p'),
      );
      expect(r.meanings.map((m) => m.code), contains(RelationCode.fathersWife));
      // center s -> target f : stepfather? mothersHusband? s's mother p married f => mothersHusband
      final r2 = engine.resolve(
        centerId: PersonId('s'),
        targetId: PersonId('f'),
      );
      expect(
        r2.meanings.map((m) => m.code),
        contains(RelationCode.mothersHusband),
      );
    });
  });
}
