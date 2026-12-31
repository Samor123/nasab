import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../support/kinship_builders.dart';

void main() {
  test('spouse consummation input creates contracted or consummated union', () {
    final FamilyTree tree = testTree(
      id: 'spouse-consummation',
      people: <Person>[testPerson('m', sex: PersonSex.male, name: 'أحمد')],
    );
    final AddPersonSession session = AddPersonSession(
      tree: tree,
      subjectId: PersonId('m'),
    );
    session.setRelation(AddRelativeKind.wife);
    session.setNewPersonName('مريم');
    session.setSpouseConsummated(false);
    expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
    final AddPersonSaved saved =
        session.save(latestTree: tree) as AddPersonSaved;
    final UnionPeriod union = saved.tree.unions.single;
    expect(union.state, UnionState.contracted);
    expect(union.consummation, ConsummationStatus.notConsummated);
    expect(union.isConsummatedForMahram, isFalse);
  });

  test('declared claim blocks until acknowledged and ack ids persist', () {
    final FamilyTree tree = testTree(
      id: 'claim-ack',
      people: <Person>[
        testPerson('m', sex: PersonSex.male, name: 'أحمد'),
        testPerson('w', sex: PersonSex.female, name: 'سارة'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'm',
          relativeId: 'w',
          relation: ClaimRelation.fullSister,
        ),
      ],
    );
    final AddPersonSession session = AddPersonSession(
      tree: tree,
      subjectId: PersonId('m'),
    );
    session.setRelation(AddRelativeKind.wife);
    session.setTargetMode(AddTargetMode.existingPerson);
    session.setExistingTarget(PersonId('w'));
    expect(
      session.plan.problems.map((AddPersonProblem p) => p.code),
      contains(AddPersonProblemCode.claimWarningPending),
    );
    expect(session.plan.claimWarnings.single.claimId, ClaimId('c1'));
    expect(session.plan.canSave, isFalse);
    expect(session.save(latestTree: tree), isA<AddPersonRejected>());

    session.setAcknowledgeClaimWarnings(true);
    expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
    final AddPersonSaved saved =
        session.save(latestTree: tree) as AddPersonSaved;
    expect(saved.tree.unions.single.acknowledgedClaimIds, <ClaimId>[
      ClaimId('c1'),
    ]);
  });

  test('legacy AddRelativeDraft honors spouse consummation flag', () {
    final FamilyTree tree = testTree(
      id: 'legacy-spouse',
      people: <Person>[testPerson('m', sex: PersonSex.male, name: 'أحمد')],
    );
    final AddRelativeSession session = AddRelativeSession(
      tree: tree,
      subjectId: PersonId('m'),
    );
    session.setRelation(AddRelativeKind.wife);
    session.setNewPersonName('هند');
    final AddRelativeDraft draft = session.draft.copyWith(
      spouseConsummated: false,
    );
    expect(draft.spouseConsummated, isFalse);
  });
}
