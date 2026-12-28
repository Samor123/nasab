import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

Person _person(String id, {String? name, PersonSex? sex}) =>
    Person(id: PersonId(id), displayName: name ?? id, sex: sex);

ParentLink _link(
  String parentId,
  String childId,
  ParentRole role, {
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parentId),
  childId: PersonId(childId),
  role: role,
  type: type,
  status: status,
);

UnionPeriod _union(
  String id,
  String personAId,
  String personBId, {
  UnionState state = UnionState.current,
  PartialDate? start,
  PartialDate? end,
}) => UnionPeriod(
  id: UnionId(id),
  personAId: PersonId(personAId),
  personBId: PersonId(personBId),
  state: state,
  start: start,
  end: end,
);

GraphValidationResult _validate({
  PersonId? ownerId,
  List<Person> people = const <Person>[],
  List<ParentLink> parentLinks = const <ParentLink>[],
  List<UnionPeriod> unions = const <UnionPeriod>[],
  List<RelationClaim> claims = const <RelationClaim>[],
  List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
}) => const GraphValidator().validate(
  ownerId: ownerId,
  people: people,
  parentLinks: parentLinks,
  unions: unions,
  claims: claims,
  duplicateSuspicions: duplicateSuspicions,
);

void main() {
  group('valid graphs', () {
    test('accepts empty and owner-bound trees', () {
      expect(_validate().isValid, isTrue);
      final List<Person> people = <Person>[_person('p1'), _person('p2')];
      expect(
        _validate(ownerId: PersonId('p1'), people: people).isValid,
        isTrue,
      );
    });

    test('accepts all three synthetic fixture trees through the adapter', () {
      final QaFamilyDataset dataset = QaFamilyDataset.load();
      final Map<String, FamilyTree> trees = <String, FamilyTree>{
        for (final QaFamilyTree tree in dataset.trees)
          tree.id: domainTreeFromFixture(tree),
      };

      final FamilyTree base = trees['base']!;
      expect(base.people, hasLength(8));
      expect(base.parentLinks, hasLength(10));
      expect(base.unions, hasLength(1));
      expect(
        base.parentLinks.every(
          (ParentLink l) => l.establishesBiologicalLineage,
        ),
        isTrue,
      );
      expect(base.personById(PersonId('p1'))!.displayName, 'محمد');
      expect(base.personById(PersonId('p1'))!.sex, PersonSex.male);
      expect(base.personById(PersonId('p2'))!.sex, PersonSex.female);

      final FamilyTree affinity = trees['affinity']!;
      expect(affinity.people, hasLength(7));
      expect(affinity.parentLinks, hasLength(4));
      expect(affinity.unions, hasLength(3));

      final FamilyTree unknown = trees['unknown']!;
      expect(unknown.people, hasLength(4));
      expect(unknown.parentLinks, hasLength(2));
      expect(unknown.unions, isEmpty);
      expect(unknown.personById(PersonId('p1'))!.sex, isNull);
    });

    test('accepts remarriage and shared ancestors', () {
      final List<Person> people = <Person>[
        _person('g1'),
        _person('g2'),
        _person('f1'),
        _person('f2'),
        _person('c1'),
        _person('c2'),
      ];
      final List<ParentLink> links = <ParentLink>[
        _link('g1', 'f1', ParentRole.father),
        _link('g2', 'f1', ParentRole.mother),
        _link('g1', 'f2', ParentRole.father),
        _link('g2', 'f2', ParentRole.mother),
        _link('f1', 'c1', ParentRole.father),
        _link('f2', 'c2', ParentRole.father),
      ];
      final List<UnionPeriod> unions = <UnionPeriod>[
        _union('u1', 'c1', 'c2'),
        _union('u2', 'c1', 'c2', state: UnionState.revocablyDivorced),
        _union('u3', 'g1', 'g2'),
      ];
      final GraphValidationResult result = _validate(
        people: people,
        parentLinks: links,
        unions: unions,
      );
      expect(result.isValid, isTrue, reason: result.issues.join('\n'));
    });
  });

  group('identity and reference integrity', () {
    test('rejects duplicate person ids', () {
      final GraphValidationResult result = _validate(
        people: <Person>[
          _person('p1', name: 'أحمد'),
          _person('p1', name: 'أحمد'),
        ],
      );
      expect(result.issues, hasLength(1));
      expect(result.issues.single.code, GraphIssueCode.duplicatePersonId);
      expect(result.issues.single.personIds, <PersonId>[PersonId('p1')]);
    });

    test('rejects an owner who is not a person in the tree', () {
      final GraphValidationResult result = _validate(
        ownerId: PersonId('p9'),
        people: <Person>[_person('p1')],
      );
      expect(result.issues, hasLength(1));
      expect(result.issues.single.code, GraphIssueCode.unknownOwner);
    });

    test('rejects parent links that reference unknown people', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1')],
        parentLinks: <ParentLink>[
          _link('p9', 'p1', ParentRole.father),
          _link('p1', 'p8', ParentRole.mother),
        ],
      );
      expect(
        result.issues.map((GraphIssue issue) => issue.code),
        everyElement(GraphIssueCode.unknownPerson),
      );
      expect(
        result.issues.expand((GraphIssue issue) => issue.personIds),
        containsAll(<PersonId>[PersonId('p9'), PersonId('p8')]),
      );
    });

    test('rejects duplicate parent links and duplicate union ids', () {
      final GraphValidationResult linkResult = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link('p1', 'p2', ParentRole.father),
        ],
      );
      expect(linkResult.issues, hasLength(1));
      expect(linkResult.issues.single.code, GraphIssueCode.duplicateParentLink);

      final GraphValidationResult statusVariant = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link(
            'p1',
            'p2',
            ParentRole.father,
            status: ParentLinkStatus.provisional,
          ),
        ],
      );
      expect(
        statusVariant.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.duplicateParentLink],
      );

      final GraphValidationResult unionResult = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        unions: <UnionPeriod>[
          _union('u1', 'p1', 'p2'),
          _union('u1', 'p2', 'p1'),
        ],
      );
      expect(unionResult.issues, hasLength(1));
      expect(unionResult.issues.single.code, GraphIssueCode.duplicateUnionId);
    });

    test('rejects self parenthood and self unions', () {
      final GraphValidationResult parentResult = _validate(
        people: <Person>[_person('p1')],
        parentLinks: <ParentLink>[_link('p1', 'p1', ParentRole.father)],
      );
      expect(parentResult.issues, hasLength(1));
      expect(parentResult.issues.single.code, GraphIssueCode.selfParentLink);
      expect(parentResult.issues.single.role, ParentRole.father);

      final GraphValidationResult unionResult = _validate(
        people: <Person>[_person('p1')],
        unions: <UnionPeriod>[_union('u1', 'p1', 'p1')],
      );
      expect(unionResult.issues, hasLength(1));
      expect(unionResult.issues.single.code, GraphIssueCode.selfUnion);
    });

    test('rejects a union that references a person outside the tree', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1')],
        unions: <UnionPeriod>[_union('u1', 'p1', 'p2')],
      );
      expect(result.issues, hasLength(1));
      expect(result.issues.single.code, GraphIssueCode.unknownPerson);
      expect(result.issues.single.personIds, <PersonId>[PersonId('p2')]);
    });
  });

  group('parent role conflicts', () {
    test('rejects two confirmed biological fathers and two mothers', () {
      final List<Person> people = <Person>[
        _person('father1'),
        _person('father2'),
        _person('mother1'),
        _person('mother2'),
        _person('child'),
      ];
      final GraphValidationResult fathers = _validate(
        people: people,
        parentLinks: <ParentLink>[
          _link('father1', 'child', ParentRole.father),
          _link('father2', 'child', ParentRole.father),
        ],
      );
      expect(fathers.issues, hasLength(1));
      final GraphIssue fatherIssue = fathers.issues.single;
      expect(fatherIssue.code, GraphIssueCode.conflictingBiologicalParent);
      expect(fatherIssue.role, ParentRole.father);
      expect(fatherIssue.personIds, <PersonId>[
        PersonId('child'),
        PersonId('father1'),
        PersonId('father2'),
      ]);

      final GraphValidationResult mothers = _validate(
        people: people,
        parentLinks: <ParentLink>[
          _link('mother1', 'child', ParentRole.mother),
          _link('mother2', 'child', ParentRole.mother),
        ],
      );
      expect(mothers.issues, hasLength(1));
      expect(mothers.issues.single.role, ParentRole.mother);
    });

    test(
      'allows a second biological parent only as underReview or provisional',
      () {
        final List<Person> people = <Person>[
          _person('father1'),
          _person('father2'),
          _person('child'),
        ];
        final GraphValidationResult underReview = _validate(
          people: people,
          parentLinks: <ParentLink>[
            _link('father1', 'child', ParentRole.father),
            _link(
              'father2',
              'child',
              ParentRole.father,
              status: ParentLinkStatus.underReview,
            ),
          ],
        );
        expect(
          underReview.isValid,
          isTrue,
          reason: underReview.issues.join('\n'),
        );

        final GraphValidationResult provisional = _validate(
          people: people,
          parentLinks: <ParentLink>[
            _link('father1', 'child', ParentRole.father),
            _link(
              'father2',
              'child',
              ParentRole.father,
              status: ParentLinkStatus.provisional,
            ),
          ],
        );
        expect(
          provisional.isValid,
          isTrue,
          reason: provisional.issues.join('\n'),
        );
      },
    );

    test('allows adoptive or foster parents next to a biological parent', () {
      final List<Person> people = <Person>[
        _person('bioFather'),
        _person('adoptiveFather'),
        _person('fosterMother'),
        _person('child'),
      ];
      final GraphValidationResult result = _validate(
        people: people,
        parentLinks: <ParentLink>[
          _link('bioFather', 'child', ParentRole.father),
          _link(
            'adoptiveFather',
            'child',
            ParentRole.father,
            type: ParentLinkType.adoptive,
          ),
          _link(
            'fosterMother',
            'child',
            ParentRole.mother,
            type: ParentLinkType.foster,
          ),
        ],
      );
      expect(result.isValid, isTrue, reason: result.issues.join('\n'));
    });

    test('rejects one person recorded as both father and mother', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link('p1', 'p2', ParentRole.mother),
        ],
      );
      expect(result.issues, hasLength(1));
      expect(result.issues.single.code, GraphIssueCode.parentRoleAmbiguous);
      expect(result.issues.single.personIds, <PersonId>[
        PersonId('p2'),
        PersonId('p1'),
      ]);
    });
  });

  group('ancestry cycles', () {
    test('rejects a two-person parenthood cycle', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link('p2', 'p1', ParentRole.father),
        ],
      );
      expect(result.issues, hasLength(1));
      final GraphIssue issue = result.issues.single;
      expect(issue.code, GraphIssueCode.ancestryCycle);
      expect(issue.cycle.first, issue.cycle.last);
      expect(issue.cycle.toSet(), <PersonId>{PersonId('p1'), PersonId('p2')});
      expect(issue.cycle, hasLength(3));
    });

    test('rejects a grandparent to grandchild cycle across generations', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1'), _person('p2'), _person('p3')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link('p2', 'p3', ParentRole.father),
          _link('p3', 'p1', ParentRole.father),
        ],
      );
      expect(result.issues, hasLength(1));
      final GraphIssue issue = result.issues.single;
      expect(issue.code, GraphIssueCode.ancestryCycle);
      expect(issue.cycle.first, issue.cycle.last);
      expect(issue.cycle.toSet(), hasLength(3));
      expect(issue.cycle, hasLength(4));
    });

    test('rejects a cycle even when the closing link is underReview', () {
      final GraphValidationResult result = _validate(
        people: <Person>[_person('p1'), _person('p2')],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', ParentRole.father),
          _link(
            'p2',
            'p1',
            ParentRole.mother,
            status: ParentLinkStatus.underReview,
          ),
        ],
      );
      expect(result.issues, hasLength(1));
      expect(result.issues.single.code, GraphIssueCode.ancestryCycle);
    });

    test(
      'allows shared ancestors and cousin marriage without parenthood cycles',
      () {
        final List<Person> people = <Person>[
          _person('g1'),
          _person('g2'),
          _person('f1'),
          _person('f2'),
          _person('c1'),
          _person('c2'),
          _person('grandchild'),
        ];
        final List<ParentLink> links = <ParentLink>[
          _link('g1', 'f1', ParentRole.father),
          _link('g2', 'f1', ParentRole.mother),
          _link('g1', 'f2', ParentRole.father),
          _link('g2', 'f2', ParentRole.mother),
          _link('f1', 'c1', ParentRole.father),
          _link('f2', 'c2', ParentRole.mother),
          _link('c1', 'grandchild', ParentRole.father),
          _link('c2', 'grandchild', ParentRole.mother),
        ];
        final GraphValidationResult result = _validate(
          people: people,
          parentLinks: links,
          unions: <UnionPeriod>[_union('u1', 'c1', 'c2')],
        );
        expect(result.isValid, isTrue, reason: result.issues.join('\n'));
      },
    );
  });

  group('union dates', () {
    test(
      'reports reversed union periods and current unions with an end date',
      () {
        final List<Person> people = <Person>[_person('p1'), _person('p2')];
        final GraphValidationResult reversed = _validate(
          people: people,
          unions: <UnionPeriod>[
            _union(
              'u1',
              'p1',
              'p2',
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2010),
              end: PartialDate.year(2000),
            ),
          ],
        );
        expect(reversed.issues, hasLength(1));
        expect(reversed.issues.single.code, GraphIssueCode.unionEndBeforeStart);

        final GraphValidationResult currentEnded = _validate(
          people: people,
          unions: <UnionPeriod>[
            _union('u1', 'p1', 'p2', end: PartialDate.year(2020)),
          ],
        );
        expect(currentEnded.issues, hasLength(1));
        expect(
          currentEnded.issues.single.code,
          GraphIssueCode.currentUnionHasEndDate,
        );

        final GraphValidationResult validEnded = _validate(
          people: people,
          unions: <UnionPeriod>[
            _union(
              'u1',
              'p1',
              'p2',
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2000),
              end: PartialDate.year(2005),
            ),
          ],
        );
        expect(
          validEnded.isValid,
          isTrue,
          reason: validEnded.issues.join('\n'),
        );
      },
    );
  });

  group('claims and duplicate suspicions', () {
    final List<Person> people = <Person>[
      _person('a', sex: PersonSex.male),
      _person('b', sex: PersonSex.male),
      _person('c', sex: PersonSex.male),
    ];

    RelationClaim claim(
      String id,
      String subject,
      String relative, {
      ClaimRelation relation = ClaimRelation.brotherUnspecified,
    }) => RelationClaim(
      id: ClaimId(id),
      subjectId: PersonId(subject),
      relativeId: PersonId(relative),
      relation: relation,
    );

    DuplicateSuspicion suspicion(String id, String first, String second) =>
        DuplicateSuspicion(
          id: SuspicionId(id),
          firstPersonId: PersonId(first),
          secondPersonId: PersonId(second),
        );

    test('accepts valid claims and suspicions on persons in the tree', () {
      final GraphValidationResult result = _validate(
        people: people,
        claims: <RelationClaim>[
          claim('c1', 'a', 'b'),
          claim('c2', 'a', 'c', relation: ClaimRelation.maternalUncle),
          claim('c3', 'b', 'a', relation: ClaimRelation.paternalUncle),
        ],
        duplicateSuspicions: <DuplicateSuspicion>[
          suspicion('s1', 'a', 'b'),
          suspicion('s2', 'b', 'c'),
        ],
      );
      expect(result.isValid, isTrue, reason: result.issues.join('\n'));

      final FamilyGraphException? error = () {
        try {
          FamilyTree.fromParts(
            id: FamilyTreeId('valid-claims'),
            name: 'claims',
            people: people,
            claims: <RelationClaim>[claim('c1', 'a', 'b')],
            duplicateSuspicions: <DuplicateSuspicion>[
              suspicion('s1', 'a', 'c'),
            ],
          );
        } on FamilyGraphException catch (exception) {
          return exception;
        }
        return null;
      }();
      expect(error, isNull);
    });

    test('rejects duplicate ids, duplicate facts, self and unknown claims', () {
      final GraphValidationResult duplicateId = _validate(
        people: people,
        claims: <RelationClaim>[claim('c1', 'a', 'b'), claim('c1', 'a', 'c')],
      );
      expect(
        duplicateId.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.duplicateClaimId],
      );

      final GraphValidationResult duplicateFact = _validate(
        people: people,
        claims: <RelationClaim>[claim('c1', 'a', 'b'), claim('c2', 'a', 'b')],
      );
      expect(
        duplicateFact.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.duplicateClaim],
      );

      final GraphValidationResult self = _validate(
        people: people,
        claims: <RelationClaim>[claim('c1', 'a', 'a')],
      );
      expect(
        self.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.claimSelfReference],
      );

      final GraphValidationResult unknown = _validate(
        people: people,
        claims: <RelationClaim>[
          claim('c1', 'a', 'ghost'),
          claim('c2', 'missing', 'b'),
        ],
      );
      expect(
        unknown.issues.map((GraphIssue issue) => issue.code),
        everyElement(GraphIssueCode.unknownPerson),
      );
      expect(
        unknown.issues.expand((GraphIssue issue) => issue.personIds),
        containsAll(<PersonId>[PersonId('ghost'), PersonId('missing')]),
      );
    });

    test('rejects duplicate, reversed, self and unknown suspicions', () {
      final GraphValidationResult duplicateId = _validate(
        people: people,
        duplicateSuspicions: <DuplicateSuspicion>[
          suspicion('s1', 'a', 'b'),
          suspicion('s1', 'b', 'c'),
        ],
      );
      expect(
        duplicateId.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.duplicateSuspicionId],
      );

      final GraphValidationResult duplicatePair = _validate(
        people: people,
        duplicateSuspicions: <DuplicateSuspicion>[
          suspicion('s1', 'a', 'b'),
          suspicion('s2', 'b', 'a'),
        ],
      );
      expect(
        duplicatePair.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.duplicateSuspicion],
      );

      final GraphValidationResult self = _validate(
        people: people,
        duplicateSuspicions: <DuplicateSuspicion>[suspicion('s1', 'a', 'a')],
      );
      expect(
        self.issues.map((GraphIssue issue) => issue.code),
        <GraphIssueCode>[GraphIssueCode.selfDuplicateSuspicion],
      );

      final GraphValidationResult unknown = _validate(
        people: people,
        duplicateSuspicions: <DuplicateSuspicion>[
          suspicion('s1', 'a', 'ghost'),
          suspicion('s2', 'missing', 'b'),
        ],
      );
      expect(
        unknown.issues.map((GraphIssue issue) => issue.code),
        everyElement(GraphIssueCode.unknownPerson),
      );
      expect(
        unknown.issues.expand((GraphIssue issue) => issue.personIds),
        containsAll(<PersonId>[PersonId('ghost'), PersonId('missing')]),
      );
    });
  });
}
