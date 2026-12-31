import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/breastfeeding_link.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/validation/graph_validator.dart';
import 'package:nasab/domain/validation/mahram_gate.dart';

Person _p(
  String id, {
  PersonSex? sex,
  PersonLifeStatus life = PersonLifeStatus.unknown,
  PartialDate? birth,
  PartialDate? death,
}) => Person(
  id: PersonId(id),
  displayName: id,
  sex: sex,
  lifeStatus: life,
  birthDate: birth,
  deathDate: death,
);

ParentLink _father(String parent, String child) => ParentLink(
  parentId: PersonId(parent),
  childId: PersonId(child),
  role: ParentRole.father,
  type: ParentLinkType.biological,
  status: ParentLinkStatus.confirmed,
);

ParentLink _mother(String parent, String child) => ParentLink(
  parentId: PersonId(parent),
  childId: PersonId(child),
  role: ParentRole.mother,
  type: ParentLinkType.biological,
  status: ParentLinkStatus.confirmed,
);

UnionPeriod _u(
  String id,
  String a,
  String b, {
  UnionState state = UnionState.current,
  ConsummationStatus consummation = ConsummationStatus.unknown,
  PartialDate? start,
  PartialDate? end,
}) => UnionPeriod(
  id: UnionId(id),
  personAId: PersonId(a),
  personBId: PersonId(b),
  state: state,
  consummation: consummation,
  start: start,
  end: end,
);

Set<UnionForbiddenReason> _reasons(GraphValidationResult result) => result
    .issues
    .where((GraphIssue i) => i.code == GraphIssueCode.forbiddenUnion)
    .map((GraphIssue i) => i.reason)
    .whereType<UnionForbiddenReason>()
    .toSet();

GraphValidationResult _validate({
  required List<Person> people,
  List<ParentLink> links = const <ParentLink>[],
  List<UnionPeriod> unions = const <UnionPeriod>[],
  List<BreastfeedingLink> milk = const <BreastfeedingLink>[],
  List<RelationClaim> claims = const <RelationClaim>[],
}) => const GraphValidator().validate(
  ownerId: null,
  people: people,
  parentLinks: links,
  unions: unions,
  breastfeedingLinks: milk,
  claims: claims,
);

void main() {
  group('23 categories: lineage for both genders at full depth', () {
    test('ancestors and descendants', () {
      final List<Person> people = <Person>[
        _p('ggm', sex: PersonSex.female),
        _p('gm', sex: PersonSex.female),
        _p('m', sex: PersonSex.female),
        _p('man', sex: PersonSex.male),
        _p('child', sex: PersonSex.female),
        _p('grand', sex: PersonSex.female),
        _p('w', sex: PersonSex.female),
      ];
      final List<ParentLink> links = <ParentLink>[
        _mother('ggm', 'gm'),
        _mother('gm', 'm'),
        _mother('m', 'man'),
        _father('man', 'child'),
        _mother('w', 'child'),
        _mother('child', 'grand'),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[_u('u1', 'man', 'gm'), _u('u2', 'man', 'grand')],
      );
      expect(_reasons(r), contains(UnionForbiddenReason.lineageAscendant));
    });

    test('female perspective ascendants, descendants and siblings', () {
      final List<Person> people = <Person>[
        _p('fg', sex: PersonSex.male),
        _p('f', sex: PersonSex.male),
        _p('woman', sex: PersonSex.female),
        _p('s1', sex: PersonSex.male),
        _p('s2', sex: PersonSex.male),
        _p('mother1', sex: PersonSex.female),
        _p('mother2', sex: PersonSex.female),
        _p('son', sex: PersonSex.male),
        _p('gs', sex: PersonSex.male),
        _p('gw', sex: PersonSex.female),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('fg', 'f'),
        _mother('mother1', 'f'),
        _father('f', 'woman'),
        _father('f', 's1'),
        _father('f', 's2'),
        _mother('mother2', 's2'),
        _father('woman', 'son'),
        _father('son', 'gs'),
        _mother('gw', 'son'),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u('u1', 'woman', 'fg'),
          _u('u2', 'woman', 's1'),
          _u('u3', 'woman', 's2'),
          _u('u4', 'woman', 'gs'),
        ],
      );
      expect(
        _reasons(r),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.lineageAscendant,
          UnionForbiddenReason.lineageSiblings,
        ]),
      );
    });

    test('female perspective uncles, aunts, nephews and nieces', () {
      final List<Person> people = <Person>[
        _p('gf', sex: PersonSex.male),
        _p('gm', sex: PersonSex.female),
        _p('f', sex: PersonSex.male),
        _p('m', sex: PersonSex.female),
        _p('fBrother', sex: PersonSex.male),
        _p('mSister', sex: PersonSex.female),
        _p('woman', sex: PersonSex.female),
        _p('brother', sex: PersonSex.male),
        _p('sister', sex: PersonSex.female),
        _p('brotherSon', sex: PersonSex.male),
        _p('sisterDaughter', sex: PersonSex.female),
        _p('brotherWife', sex: PersonSex.female),
        _p('sisterHusband', sex: PersonSex.male),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('gf', 'f'),
        _mother('gm', 'f'),
        _father('gf', 'fBrother'),
        _mother('gm', 'fBrother'),
        _father('gf', 'm'),
        _mother('gm', 'm'),
        _father('gf', 'mSister'),
        _mother('gm', 'mSister'),
        _father('f', 'woman'),
        _mother('m', 'woman'),
        _father('f', 'brother'),
        _mother('m', 'brother'),
        _father('f', 'sister'),
        _mother('m', 'sister'),
        _father('brother', 'brotherSon'),
        _mother('brotherWife', 'brotherSon'),
        _mother('sister', 'sisterDaughter'),
        _father('sisterHusband', 'sisterDaughter'),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u('u1', 'woman', 'fBrother'),
          _u('u2', 'woman', 'mSister'),
          _u('u3', 'woman', 'brotherSon'),
          _u('u4', 'woman', 'sisterDaughter'),
        ],
      );
      expect(
        _reasons(r),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.lineageUncleAunt,
          UnionForbiddenReason.lineageNephewNiece,
        ]),
      );
    });

    test('siblings and uncles/aunts and nephews/nieces', () {
      final List<Person> people = <Person>[
        _p('gf', sex: PersonSex.male),
        _p('gm', sex: PersonSex.female),
        _p('f', sex: PersonSex.male),
        _p('uncle', sex: PersonSex.male),
        _p('aunt', sex: PersonSex.female),
        _p('mother', sex: PersonSex.female),
        _p('mUncle', sex: PersonSex.male),
        _p('mSister', sex: PersonSex.female),
        _p('man', sex: PersonSex.male),
        _p('sister', sex: PersonSex.female),
        _p('brother', sex: PersonSex.male),
        _p('brotherDaughter', sex: PersonSex.female),
        _p('sisterSon', sex: PersonSex.male),
        _p('mGf', sex: PersonSex.male),
        _p('mGm', sex: PersonSex.female),
        _p('brotherWife', sex: PersonSex.female),
        _p('sisterHusband', sex: PersonSex.male),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('gf', 'f'),
        _mother('gm', 'f'),
        _father('gf', 'uncle'),
        _mother('gm', 'uncle'),
        _father('gf', 'aunt'),
        _mother('gm', 'aunt'),
        _father('f', 'man'),
        _mother('mother', 'man'),
        _mother('mother', 'sister'),
        _mother('mother', 'brother'),
        _father('mGf', 'mother'),
        _mother('mGm', 'mother'),
        _mother('mGm', 'mUncle'),
        _father('mGf', 'mUncle'),
        _mother('mGm', 'mSister'),
        _father('mGf', 'mSister'),
        _father('f', 'sister'),
        _father('f', 'brother'),
        _father('brother', 'brotherDaughter'),
        _mother('brotherWife', 'brotherDaughter'),
        _mother('sister', 'sisterSon'),
        _father('sisterHusband', 'sisterSon'),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u('u1', 'man', 'sister'), // full sister
          _u('u2', 'man', 'aunt'), // paternal aunt
          _u('u3', 'man', 'mSister'), // maternal aunt
          _u('u4', 'man', 'brotherDaughter'),
          _u('u5', 'man', 'sisterSon'),
        ],
      );
      expect(
        _reasons(r),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.lineageSiblings,
          UnionForbiddenReason.lineageUncleAunt,
          UnionForbiddenReason.lineageNephewNiece,
        ]),
      );
      // Cousin is allowed.
      final List<Person> cPeople = <Person>[
        _p('gf', sex: PersonSex.male),
        _p('f1', sex: PersonSex.male),
        _p('f2', sex: PersonSex.male),
        _p('son1', sex: PersonSex.male),
        _p('daughter2', sex: PersonSex.female),
      ];
      final GraphValidationResult cousin = _validate(
        people: cPeople,
        links: <ParentLink>[
          _father('gf', 'f1'),
          _father('gf', 'f2'),
          _father('f1', 'son1'),
          _father('f2', 'daughter2'),
        ],
        unions: <UnionPeriod>[_u('u1', 'son1', 'daughter2')],
      );
      expect(_reasons(cousin), isEmpty);
    });
  });

  group('breastfeeding mahram', () {
    test('milk mother, father, siblings, aunts and nieces are forbidden', () {
      final List<Person> people = <Person>[
        _p('nurse', sex: PersonSex.female),
        _p('nurseHusband', sex: PersonSex.male),
        _p('nurseSister', sex: PersonSex.female),
        _p('nurseDaughter', sex: PersonSex.female),
        _p('otherChild', sex: PersonSex.male),
        _p('child', sex: PersonSex.male),
        _p('milUncle', sex: PersonSex.male),
        _p('ngf', sex: PersonSex.male),
        _p('ngm', sex: PersonSex.female),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('nurseHusband', 'nurseDaughter'),
        _mother('nurse', 'nurseDaughter'),
        _mother('nurse', 'otherChild'),
        _father('ngf', 'nurse'),
        _mother('ngm', 'nurse'),
        _father('ngf', 'nurseSister'),
        _mother('ngm', 'nurseSister'),
      ];
      final List<BreastfeedingLink> milk = <BreastfeedingLink>[
        BreastfeedingLink(
          childId: PersonId('child'),
          wetNurseId: PersonId('nurse'),
          wetNurseHusbandId: PersonId('nurseHusband'),
        ),
        BreastfeedingLink(
          childId: PersonId('otherChild'),
          wetNurseId: PersonId('nurse'),
        ),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: links,
        milk: milk,
        unions: <UnionPeriod>[
          _u('u1', 'child', 'nurse'),
          _u('u2', 'child', 'nurseHusband'),
          _u('u3', 'child', 'nurseDaughter'),
          _u('u4', 'child', 'otherChild'),
          _u('u5', 'child', 'nurseSister'),
        ],
      );
      expect(_reasons(r), contains(UnionForbiddenReason.breastfeedingKinship));
      // Breastfeeding never creates biological lineage.
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('milk-ok'),
        name: 'milk-ok',
        people: people,
        parentLinks: links,
        breastfeedingLinks: milk,
        unions: const <UnionPeriod>[],
      );
      expect(
        tree.parentLinks.any((ParentLink l) => l.childId == PersonId('child')),
        isFalse,
      );

      final GraphValidationResult sex = _validate(
        people: <Person>[
          _p('maleNurse', sex: PersonSex.male),
          _p('kid'),
        ],
        milk: <BreastfeedingLink>[
          BreastfeedingLink(
            childId: PersonId('kid'),
            wetNurseId: PersonId('maleNurse'),
          ),
        ],
      );
      expect(
        sex.issues.map((GraphIssue i) => i.code),
        contains(GraphIssueCode.breastfeedingWetNurseSexMismatch),
      );
    });
  });

  group('affinity (in-law) rules', () {
    test(
      'wife mother/ancestors forbidden by contract even without consummation',
      () {
        final List<Person> people = <Person>[
          _p('man', sex: PersonSex.male),
          _p('wife', sex: PersonSex.female),
          _p('mother', sex: PersonSex.female),
          _p('gm', sex: PersonSex.female),
        ];
        final GraphValidationResult r = _validate(
          people: people,
          links: <ParentLink>[
            _mother('mother', 'wife'),
            _mother('gm', 'mother'),
          ],
          unions: <UnionPeriod>[
            _u(
              'u1',
              'man',
              'wife',
              state: UnionState.contracted,
              consummation: ConsummationStatus.notConsummated,
            ),
            _u('u2', 'man', 'mother'),
            _u('u3', 'man', 'gm'),
          ],
        );
        expect(_reasons(r), contains(UnionForbiddenReason.spouseAscendant));
        // After divorce/death the prohibition persists.
        final GraphValidationResult ended = _validate(
          people: people,
          links: <ParentLink>[_mother('mother', 'wife')],
          unions: <UnionPeriod>[
            _u('u1', 'man', 'wife', state: UnionState.irrevocablyDivorced),
            _u('u2', 'man', 'mother', state: UnionState.current),
          ],
        );
        expect(_reasons(ended), contains(UnionForbiddenReason.spouseAscendant));
      },
    );

    test('stepdaughter only after consummation, stepfather same', () {
      final List<Person> people = <Person>[
        _p('man', sex: PersonSex.male),
        _p('wife', sex: PersonSex.female),
        _p('daughter', sex: PersonSex.female),
        _p('daughterDaughter', sex: PersonSex.female),
        _p('otherFather', sex: PersonSex.male),
      ];
      final List<ParentLink> links = <ParentLink>[
        _mother('wife', 'daughter'),
        _father('otherFather', 'daughter'),
        _mother('daughter', 'daughterDaughter'),
      ];
      final GraphValidationResult unconsummatedDaughter = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u(
            'u1',
            'man',
            'wife',
            state: UnionState.contracted,
            consummation: ConsummationStatus.notConsummated,
          ),
          _u('u2', 'man', 'daughter'),
        ],
      );
      expect(_reasons(unconsummatedDaughter), isEmpty);
      final GraphValidationResult unconsummatedGranddaughter = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u(
            'u1',
            'man',
            'wife',
            state: UnionState.contracted,
            consummation: ConsummationStatus.notConsummated,
          ),
          _u('u3', 'man', 'daughterDaughter'),
        ],
      );
      expect(_reasons(unconsummatedGranddaughter), isEmpty);

      final GraphValidationResult consummated = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u(
            'u1',
            'man',
            'wife',
            state: UnionState.current,
            consummation: ConsummationStatus.consummated,
          ),
          _u('u2', 'man', 'daughter'),
        ],
      );
      expect(
        _reasons(consummated),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.stepdaughter,
          UnionForbiddenReason.mothersHusband,
        ]),
      );
    });

    test('sons wives, fathers wives, daughters husbands, husbands sons', () {
      final GraphValidationResult sonsWife = _validate(
        people: <Person>[
          _p('man', sex: PersonSex.male),
          _p('son', sex: PersonSex.male),
          _p('sonWife', sex: PersonSex.female),
        ],
        links: <ParentLink>[_father('man', 'son')],
        unions: <UnionPeriod>[
          _u('u1', 'son', 'sonWife', state: UnionState.contracted),
          _u('u2', 'man', 'sonWife'),
        ],
      );
      expect(_reasons(sonsWife), contains(UnionForbiddenReason.sonsWife));

      final GraphValidationResult fathersWife = _validate(
        people: <Person>[
          _p('man', sex: PersonSex.male),
          _p('father', sex: PersonSex.male),
          _p('fatherWife', sex: PersonSex.female),
        ],
        links: <ParentLink>[_father('father', 'man')],
        unions: <UnionPeriod>[
          _u('u1', 'father', 'fatherWife', state: UnionState.contracted),
          _u('u2', 'man', 'fatherWife'),
        ],
      );
      expect(
        _reasons(fathersWife),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.fathersWife,
          UnionForbiddenReason.stepson,
        ]),
      );

      final GraphValidationResult daughtersHusband = _validate(
        people: <Person>[
          _p('woman', sex: PersonSex.female),
          _p('daughter', sex: PersonSex.female),
          _p('daughterHusband', sex: PersonSex.male),
        ],
        links: <ParentLink>[_mother('woman', 'daughter')],
        unions: <UnionPeriod>[
          _u('u1', 'daughter', 'daughterHusband', state: UnionState.contracted),
          _u('u2', 'woman', 'daughterHusband'),
        ],
      );
      expect(
        _reasons(daughtersHusband),
        containsAll(<UnionForbiddenReason>[
          UnionForbiddenReason.daughtersHusband,
          UnionForbiddenReason.spouseAscendant,
        ]),
      );

      final GraphValidationResult husbandSon = _validate(
        people: <Person>[
          _p('woman', sex: PersonSex.female),
          _p('husband', sex: PersonSex.male),
          _p('husbandSon', sex: PersonSex.male),
        ],
        links: <ParentLink>[_father('husband', 'husbandSon')],
        unions: <UnionPeriod>[
          _u('u1', 'woman', 'husband', state: UnionState.contracted),
          _u('u2', 'woman', 'husbandSon'),
        ],
      );
      expect(_reasons(husbandSon), contains(UnionForbiddenReason.stepson));
    });
  });

  group('combination, count and iddah', () {
    test('two sisters current, iddah and sequential with dates', () {
      final List<Person> people = <Person>[
        _p('m', sex: PersonSex.male),
        _p('f', sex: PersonSex.male),
        _p('s1', sex: PersonSex.female),
        _p('s2', sex: PersonSex.female),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('f', 's1'),
        _father('f', 's2'),
      ];
      final GraphValidationResult concurrent = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[_u('u1', 'm', 's1'), _u('u2', 'm', 's2')],
      );
      expect(_reasons(concurrent), contains(UnionForbiddenReason.twoSisters));

      final GraphValidationResult separated = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u(
            'u1',
            'm',
            's1',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2000),
            end: PartialDate.year(2005),
          ),
          _u('u2', 'm', 's2', start: PartialDate.year(2010)),
        ],
      );
      expect(_reasons(separated), isEmpty);

      final GraphValidationResult unknownDates = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u('u1', 'm', 's1', state: UnionState.irrevocablyDivorced),
          _u('u2', 'm', 's2'),
        ],
      );
      expect(
        _reasons(unknownDates),
        contains(UnionForbiddenReason.temporalUnknown),
      );

      final GraphValidationResult iddah = _validate(
        people: people,
        links: links,
        unions: <UnionPeriod>[
          _u('u1', 'm', 's1', state: UnionState.revocablyDivorced),
          _u('u2', 'm', 's2'),
        ],
      );
      expect(_reasons(iddah), contains(UnionForbiddenReason.twoSisters));
    });

    test('woman and her aunt', () {
      final List<Person> people = <Person>[
        _p('m', sex: PersonSex.male),
        _p('gf', sex: PersonSex.male),
        _p('f', sex: PersonSex.male),
        _p('aunt', sex: PersonSex.female),
        _p('w', sex: PersonSex.female),
      ];
      final GraphValidationResult r = _validate(
        people: people,
        links: <ParentLink>[
          _father('gf', 'f'),
          _father('gf', 'aunt'),
          _father('f', 'w'),
        ],
        unions: <UnionPeriod>[_u('u1', 'm', 'aunt'), _u('u2', 'm', 'w')],
      );
      expect(_reasons(r), contains(UnionForbiddenReason.womanAndAunt));
    });

    test('fifth wife, woman second union, and iddah', () {
      final List<Person> people = <Person>[
        _p('m', sex: PersonSex.male),
        for (int i = 1; i <= 5; i++) _p('w$i', sex: PersonSex.female),
        _p('h1', sex: PersonSex.male),
        _p('h2', sex: PersonSex.male),
      ];
      final GraphValidationResult fifth = _validate(
        people: people,
        unions: <UnionPeriod>[
          for (int i = 1; i <= 5; i++) _u('u$i', 'm', 'w$i'),
        ],
      );
      expect(_reasons(fifth), contains(UnionForbiddenReason.fifthWife));

      final GraphValidationResult four = _validate(
        people: people,
        unions: <UnionPeriod>[
          for (int i = 1; i <= 4; i++) _u('u$i', 'm', 'w$i'),
        ],
      );
      expect(_reasons(four), isEmpty);

      final GraphValidationResult womanTwo = _validate(
        people: people,
        unions: <UnionPeriod>[_u('u1', 'w1', 'h1'), _u('u2', 'w1', 'h2')],
      );
      expect(
        _reasons(womanTwo),
        contains(UnionForbiddenReason.womanSecondUnion),
      );

      final GraphValidationResult iddah = _validate(
        people: people,
        unions: <UnionPeriod>[
          _u('u1', 'w1', 'h1', state: UnionState.waitingPeriod),
          _u('u2', 'w1', 'h2'),
        ],
      );
      expect(_reasons(iddah), contains(UnionForbiddenReason.iddah));

      final GraphValidationResult revocable = _validate(
        people: people,
        unions: <UnionPeriod>[
          _u('u1', 'w1', 'h1', state: UnionState.revocablyDivorced),
          _u('u2', 'w1', 'h2'),
        ],
      );
      expect(_reasons(revocable), contains(UnionForbiddenReason.iddah));
    });

    test('same pair historical then current is allowed', () {
      final GraphValidationResult r = _validate(
        people: <Person>[
          _p('m', sex: PersonSex.male),
          _p('w', sex: PersonSex.female),
        ],
        unions: <UnionPeriod>[
          _u('u1', 'm', 'w', state: UnionState.irrevocablyDivorced),
          _u('u2', 'm', 'w', state: UnionState.current),
        ],
      );
      expect(_reasons(r), isEmpty);
    });
  });

  group('temporal, sex/role and scale', () {
    test('temporal impossibilities and consummation conflict', () {
      final List<Person> people = <Person>[
        _p(
          'a',
          sex: PersonSex.male,
          birth: PartialDate.year(1990),
          death: PartialDate.year(2050),
        ),
        _p('b', sex: PersonSex.female, birth: PartialDate.year(1995)),
      ];
      expect(
        _reasons(
          _validate(
            people: people,
            unions: <UnionPeriod>[
              _u('u1', 'a', 'b', start: PartialDate.year(1980)),
            ],
          ),
        ),
        contains(UnionForbiddenReason.unionBeforeBirth),
      );
      expect(
        _reasons(
          _validate(
            people: people,
            unions: <UnionPeriod>[
              _u('u1', 'a', 'b', start: PartialDate.year(2060)),
            ],
          ),
        ),
        contains(UnionForbiddenReason.unionAfterDeath),
      );
      expect(
        _reasons(
          _validate(
            people: people,
            unions: <UnionPeriod>[
              _u(
                'u1',
                'a',
                'b',
                start: PartialDate.year(2000),
                end: PartialDate.year(1980),
                state: UnionState.irrevocablyDivorced,
              ),
            ],
          ),
        ),
        contains(UnionForbiddenReason.unionEndBeforeBirth),
      );
      expect(
        _reasons(
          _validate(
            people: people,
            unions: <UnionPeriod>[
              _u(
                'u1',
                'a',
                'b',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2060),
              ),
            ],
          ),
        ),
        contains(UnionForbiddenReason.unionEndAfterDeath),
      );
      expect(
        _reasons(
          _validate(
            people: people,
            unions: <UnionPeriod>[
              _u(
                'u1',
                'a',
                'b',
                state: UnionState.contracted,
                consummation: ConsummationStatus.consummated,
              ),
            ],
          ),
        ),
        contains(UnionForbiddenReason.consummationStateConflict),
      );
    });

    test('parent sex mismatch and unknown-sex parent legacy tolerance', () {
      final GraphValidationResult bad = _validate(
        people: <Person>[
          _p('male', sex: PersonSex.male),
          _p('female', sex: PersonSex.female),
          _p('child'),
        ],
        links: <ParentLink>[
          _mother('male', 'child'),
          _father('female', 'child'),
        ],
      );
      expect(
        bad.issues.where(
          (GraphIssue i) => i.code == GraphIssueCode.parentSexMismatch,
        ),
        hasLength(2),
      );
      final GraphValidationResult unknown = _validate(
        people: <Person>[_p('unknown'), _p('child')],
        links: <ParentLink>[_father('unknown', 'child')],
      );
      expect(unknown.isValid, isTrue);
    });

    test('no >100 and no deceased skip', () {
      final List<Person> many = <Person>[
        _p('father', sex: PersonSex.male, life: PersonLifeStatus.deceased),
        _p('daughter', sex: PersonSex.female),
        for (int i = 0; i < 105; i++) _p('x$i', sex: PersonSex.male),
      ];
      final GraphValidationResult r = _validate(
        people: many,
        links: <ParentLink>[_father('father', 'daughter')],
        unions: <UnionPeriod>[
          _u('u1', 'father', 'daughter', state: UnionState.widowed),
        ],
      );
      expect(_reasons(r), contains(UnionForbiddenReason.lineageAscendant));
    });
  });

  group('scale and performance', () {
    test(
      'validates 10k people in bounded time and still rejects above 100',
      () {
        final List<Person> people = <Person>[
          for (int i = 0; i < 10000; i++)
            _p('p$i', sex: i.isEven ? PersonSex.male : PersonSex.female),
        ];
        final List<UnionPeriod> unions = <UnionPeriod>[
          for (int i = 0; i < 5000; i++)
            _u('u$i', 'p${i * 2}', 'p${i * 2 + 1}'),
        ];
        final Stopwatch stopwatch = Stopwatch()..start();
        final GraphValidationResult large = _validate(
          people: people,
          unions: unions,
        );
        stopwatch.stop();
        expect(large.isValid, isTrue, reason: large.issues.take(3).join('\n'));
        expect(stopwatch.elapsedMilliseconds, lessThan(10000));

        final GraphValidationResult forbidden = _validate(
          people: people,
          links: <ParentLink>[_father('p0', 'p1')],
          unions: unions,
        );
        expect(
          _reasons(forbidden),
          contains(UnionForbiddenReason.lineageAscendant),
        );
      },
    );
  });

  group('legacy/illustrative and claim warnings', () {
    test('strict rejects while legacy audits and blocks naming', () {
      final List<Person> people = <Person>[
        _p('m', sex: PersonSex.male),
        _p('f', sex: PersonSex.male),
        _p('s1', sex: PersonSex.female),
        _p('s2', sex: PersonSex.female),
      ];
      final List<ParentLink> links = <ParentLink>[
        _father('f', 's1'),
        _father('f', 's2'),
      ];
      final List<UnionPeriod> unions = <UnionPeriod>[
        _u('u1', 'm', 's1'),
        _u('u2', 'm', 's2'),
      ];
      expect(
        () => FamilyTree.fromParts(
          id: FamilyTreeId('strict'),
          name: 'strict',
          people: people,
          parentLinks: links,
          unions: unions,
        ),
        throwsA(isA<FamilyGraphException>()),
      );
      final FamilyTree legacy = FamilyTree.fromLegacyParts(
        id: FamilyTreeId('legacy'),
        name: 'legacy',
        people: people,
        parentLinks: links,
        unions: unions,
      );
      expect(legacy.hasMahramIssues, isTrue);
      final KinshipResolution resolution = KinshipEngine(legacy)
          .resolve(centerId: PersonId('s1'), targetId: PersonId('s2'));
      expect(resolution.isSearchIncomplete, isTrue);
      expect(resolution.provenRelationCount, 0);
      final FamilyTree illustrative = FamilyTree.fromIllustrativeParts(
        id: FamilyTreeId('illustrative'),
        name: 'illustrative',
        people: people,
        parentLinks: links,
        unions: unions,
      );
      expect(illustrative.hasMahramIssues, isFalse);
    });

    test('declared claim produces warning not blocking issue', () {
      final List<Person> people = <Person>[
        _p('a', sex: PersonSex.male),
        _p('b', sex: PersonSex.female),
      ];
      final List<RelationClaim> claims = <RelationClaim>[
        RelationClaim(
          id: ClaimId('c1'),
          subjectId: PersonId('a'),
          relativeId: PersonId('b'),
          relation: ClaimRelation.fullSister,
        ),
      ];
      final MahramCheckResult result = const MahramGate().checkCandidate(
        people: people,
        parentLinks: const <ParentLink>[],
        unions: const <UnionPeriod>[],
        breastfeedingLinks: const <BreastfeedingLink>[],
        claims: claims,
        candidateUnion: _u('u1', 'a', 'b'),
      );
      expect(result.issues, isEmpty);
      expect(result.claimWarnings.map((w) => w.claimId), <ClaimId>[
        ClaimId('c1'),
      ]);
      final GraphValidationResult whole = _validate(
        people: people,
        claims: claims,
        unions: <UnionPeriod>[_u('u1', 'a', 'b')],
      );
      expect(whole.isValid, isTrue);
    });
  });
}
