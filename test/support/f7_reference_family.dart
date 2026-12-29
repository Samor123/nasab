import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

/// Synthetic monogamous reference family for F7.
///
/// The tree owner is Ahmad (أحمد) married to Maryam (مريم). Maryam's full
/// sister is Hind (هند), married to Salem (سالم), the co-brother-in-law center
/// of the reference example. Ahmad's parents are Mohamed (محمد) and Fatima
/// (فاطمة).
FamilyTree f7ReferenceFamily({bool sonHasMotherLink = false}) {
  final List<Person> people = <Person>[
    testPerson('salem', sex: PersonSex.male, name: 'سالم'),
    testPerson('hind', sex: PersonSex.female, name: 'هند'),
    testPerson('maryam', sex: PersonSex.female, name: 'مريم'),
    testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
    testPerson('mohamed', sex: PersonSex.male, name: 'محمد'),
    testPerson('fatima', sex: PersonSex.female, name: 'فاطمة'),
    testPerson('parentsFather', sex: PersonSex.male, name: 'عبدالله'),
    testPerson('parentsMother', sex: PersonSex.female, name: 'خديجة'),
    testPerson('grandfather', sex: PersonSex.male, name: 'إبراهيم'),
    testPerson('son', sex: PersonSex.male, name: 'يوسف'),
  ];
  final List<ParentLink> parentLinks = <ParentLink>[
    fatherLink('parentsFather', 'hind'),
    motherLink('parentsMother', 'hind'),
    fatherLink('parentsFather', 'maryam'),
    motherLink('parentsMother', 'maryam'),
    fatherLink('mohamed', 'ahmad'),
    motherLink('fatima', 'ahmad'),
    fatherLink('grandfather', 'mohamed'),
    fatherLink('ahmad', 'son'),
    if (sonHasMotherLink) motherLink('maryam', 'son'),
  ];
  final List<UnionPeriod> unions = <UnionPeriod>[
    testUnion('u_salem_hind', 'salem', 'hind'),
    testUnion('u_ahmad_maryam', 'ahmad', 'maryam'),
  ];
  return testTree(
    id: 'f7_reference',
    people: people,
    parentLinks: parentLinks,
    unions: unions,
  );
}
