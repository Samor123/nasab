import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/kinship/rules/claim_rules.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/kinship_builders.dart';

FamilyTree _ownerBaseTree() => testTree(
  id: 'f13-owner',
  people: <Person>[
    testPerson('me', sex: PersonSex.male, name: 'أنا'),
    testPerson('mom', sex: PersonSex.female, name: 'أمي'),
    testPerson('dad', sex: PersonSex.male, name: 'أبي'),
    testPerson('pgf', sex: PersonSex.male, name: 'جدّي لأبي'),
    testPerson('pgm', sex: PersonSex.female, name: 'جدّتي لأبي'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('dad', 'me'),
    motherLink('mom', 'me'),
    fatherLink('pgf', 'dad'),
    motherLink('pgm', 'dad'),
  ],
);

List<RelationCode> _codes(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target))
        .meanings
        .map((RelationMeaning meaning) => meaning.code)
        .toList();

class _SiblingTypeCase {
  const _SiblingTypeCase({
    required this.relation,
    required this.kind,
    required this.sharedRole,
    required this.targetSex,
    required this.forward,
    required this.reverse,
    required this.forwardLabel,
    required this.reverseLabel,
  });

  final AddRelativeKind relation;
  final AddPersonSiblingKind kind;
  final ParentRole sharedRole;
  final PersonSex targetSex;
  final ClaimRelation forward;
  final ClaimRelation reverse;
  final String forwardLabel;
  final String reverseLabel;
}

const List<_SiblingTypeCase> _typedCases = <_SiblingTypeCase>[
  _SiblingTypeCase(
    relation: AddRelativeKind.maternalSister,
    kind: AddPersonSiblingKind.maternal,
    sharedRole: ParentRole.mother,
    targetSex: PersonSex.female,
    forward: ClaimRelation.maternalSister,
    reverse: ClaimRelation.maternalBrother,
    forwardLabel: 'أختي لأمي',
    reverseLabel: 'أخي لأمي',
  ),
  _SiblingTypeCase(
    relation: AddRelativeKind.paternalSister,
    kind: AddPersonSiblingKind.paternal,
    sharedRole: ParentRole.father,
    targetSex: PersonSex.female,
    forward: ClaimRelation.paternalSister,
    reverse: ClaimRelation.paternalBrother,
    forwardLabel: 'أختي لأبي',
    reverseLabel: 'أخي لأبي',
  ),
  _SiblingTypeCase(
    relation: AddRelativeKind.maternalBrother,
    kind: AddPersonSiblingKind.maternal,
    sharedRole: ParentRole.mother,
    targetSex: PersonSex.male,
    forward: ClaimRelation.maternalBrother,
    reverse: ClaimRelation.maternalBrother,
    forwardLabel: 'أخي لأمي',
    reverseLabel: 'أخي لأمي',
  ),
  _SiblingTypeCase(
    relation: AddRelativeKind.paternalBrother,
    kind: AddPersonSiblingKind.paternal,
    sharedRole: ParentRole.father,
    targetSex: PersonSex.male,
    forward: ClaimRelation.paternalBrother,
    reverse: ClaimRelation.paternalBrother,
    forwardLabel: 'أخي لأبي',
    reverseLabel: 'أخي لأبي',
  ),
];

void _expectSingleSharedParentLink({
  required FamilyTree tree,
  required PersonId firstId,
  required PersonId secondId,
  required PersonId sharedParentId,
  required ParentRole role,
}) {
  for (final PersonId childId in <PersonId>[firstId, secondId]) {
    final List<ParentLink> lineage = tree
        .parentLinksOfChild(childId)
        .where((ParentLink link) => link.establishesBiologicalLineage)
        .toList();
    expect(lineage, hasLength(1), reason: '${childId.value} lineage links');
    final ParentLink link = lineage.single;
    expect(link.parentId, sharedParentId);
    expect(link.role, role);
    expect(link.type, ParentLinkType.biological);
    expect(link.status, ParentLinkStatus.confirmed);
  }
}

void _expectDeclaredClaimPair({
  required FamilyTree tree,
  required PersonId firstId,
  required PersonId secondId,
  required ClaimRelation forward,
  required ClaimRelation reverse,
}) {
  expect(tree.claims, hasLength(2));
  expect(
    tree.claims.every(
      (RelationClaim claim) => claim.status == ClaimStatus.declared,
    ),
    isTrue,
  );
  final RelationClaim forwardClaim = tree
      .claimsBetween(firstId, secondId)
      .single;
  final RelationClaim reverseClaim = tree
      .claimsBetween(secondId, firstId)
      .single;
  expect(forwardClaim.relation, forward);
  expect(reverseClaim.relation, reverse);
  expect(forwardClaim.id, ClaimId('claim-1'));
  expect(reverseClaim.id, ClaimId('claim-2'));
}

void _expectRefinedSiblingMeaning({
  required KinshipResolution resolution,
  required RelationCode expectedCode,
  required String expectedLabel,
  required PersonId sharedParentId,
  required ClaimId expectedClaimId,
  required PersonId targetId,
  required KinshipLabelFormatter arabic,
}) {
  expect(resolution.meanings, hasLength(1));
  final RelationMeaning meaning = resolution.primary;
  expect(meaning.code, expectedCode);
  expect(resolution.additionalRelationCount, 0);
  expect(resolution.hasAdditionalRelations, isFalse);
  expect(resolution.pendingClaims, isEmpty);
  expect(meaning.evidenceCount, 1);
  expect(meaning.evidence, isA<SiblingEvidence>());
  final SiblingEvidence sibling = meaning.evidence! as SiblingEvidence;
  expect(sibling.kind, SiblingKind.unspecified);
  expect(sibling.sharedParentIds, <PersonId>[sharedParentId]);
  expect(meaning.claims, hasLength(1));
  expect(meaning.claims.single.id, expectedClaimId);
  expect(meaning.claims.single.status, ClaimStatus.declared);
  expect(resolution.explanations, hasLength(1));
  final RelationExplanation explanation = resolution.explanations.single;
  expect(explanation.code, expectedCode);
  expect(explanation.isClaimOnly, isFalse);
  expect(explanation.steps, hasLength(2));
  expect(explanation.steps.first.kind, RelationExplanationStepKind.toParent);
  expect(explanation.steps.first.toPersonId, sharedParentId);
  expect(explanation.steps.first.parentLink?.parentId, sharedParentId);
  expect(explanation.steps.last.kind, RelationExplanationStepKind.toChild);
  expect(explanation.steps.last.toPersonId, targetId);
  final KinshipDisplayLabel label = arabic.formatResolution(resolution);
  expect(label.primaryCode, expectedCode);
  expect(label.primary, expectedLabel);
  expect(label.allLabels, <String>[expectedLabel]);
  expect(label.additionalBadge, isNull);
  expect(label.isDeclaredOnly, isFalse);
  expect(label.notice, isNull);
  expect(label.isUndetermined, isFalse);
}

void _expectDeclarationOnlySibling({
  required KinshipResolution resolution,
  required RelationCode expectedCode,
  required String expectedLabel,
  required ClaimId expectedClaimId,
  required KinshipLabelFormatter arabic,
  required AppLocalizations localizations,
}) {
  expect(resolution.meanings, hasLength(1));
  final RelationMeaning meaning = resolution.primary;
  expect(meaning.code, expectedCode);
  expect(resolution.additionalRelationCount, 0);
  expect(resolution.hasAdditionalRelations, isFalse);
  expect(resolution.pendingClaims, isEmpty);
  expect(meaning.evidenceCount, 1);
  expect(meaning.evidence, isA<ClaimEvidence>());
  expect((meaning.evidence! as ClaimEvidence).claim.id, expectedClaimId);
  expect(meaning.claims, hasLength(1));
  expect(meaning.claims.single.id, expectedClaimId);
  expect(meaning.claims.single.status, ClaimStatus.declared);
  expect(resolution.explanations, hasLength(1));
  final RelationExplanation explanation = resolution.explanations.single;
  expect(explanation.code, expectedCode);
  expect(explanation.isClaimOnly, isTrue);
  expect(explanation.steps, isEmpty);
  final KinshipDisplayLabel label = arabic.formatResolution(resolution);
  expect(label.primaryCode, expectedCode);
  expect(label.primary, expectedLabel);
  expect(label.allLabels, <String>[expectedLabel]);
  expect(label.additionalBadge, isNull);
  expect(label.isDeclaredOnly, isTrue);
  expect(label.notice, localizations.relationDeclaredOnlyNotice);
}

void _assertTypedPair({
  required FamilyTree tree,
  required PersonId centerId,
  required PersonId targetId,
  required _SiblingTypeCase c,
  required PersonId sharedParentId,
  required KinshipLabelFormatter arabic,
}) {
  _expectSingleSharedParentLink(
    tree: tree,
    firstId: centerId,
    secondId: targetId,
    sharedParentId: sharedParentId,
    role: c.sharedRole,
  );
  _expectDeclaredClaimPair(
    tree: tree,
    firstId: centerId,
    secondId: targetId,
    forward: c.forward,
    reverse: c.reverse,
  );
  final KinshipEngine engine = KinshipEngine(tree);
  _expectRefinedSiblingMeaning(
    resolution: engine.resolve(centerId: centerId, targetId: targetId),
    expectedCode: ClaimRules.codeFor(c.forward),
    expectedLabel: c.forwardLabel,
    sharedParentId: sharedParentId,
    expectedClaimId: ClaimId('claim-1'),
    targetId: targetId,
    arabic: arabic,
  );
  _expectRefinedSiblingMeaning(
    resolution: engine.resolve(centerId: targetId, targetId: centerId),
    expectedCode: ClaimRules.codeFor(c.reverse),
    expectedLabel: c.reverseLabel,
    sharedParentId: sharedParentId,
    expectedClaimId: ClaimId('claim-2'),
    targetId: centerId,
    arabic: arabic,
  );
}

void main() {
  test('F13 owner scenario: maternal then full sister of mom share a row and relations', () {
    final FamilyTree base = _ownerBaseTree();

    // 1. Add a maternal sister for mom with a new shared grandmother.
    final AddPersonSession first = AddPersonSession(
      tree: base,
      subjectId: PersonId('mom'),
    );
    first.setRelation(AddRelativeKind.maternalSister);
    first.setNewPersonName('خالة لأم');
    expect(first.plan.missingSharedParentRoles, <ParentRole>[
      ParentRole.mother,
    ]);
    first.setSharedParentNewPerson(ParentRole.mother);
    first.setSharedParentNewName(ParentRole.mother, 'الجدة');
    expect(first.plan.canSave, isTrue, reason: '${first.plan.problems}');
    final AddPersonSaved firstSaved =
        first.save(latestTree: base) as AddPersonSaved;
    final PersonId maternalSisterId = firstSaved.createdPersonId!;
    final FamilyTree afterFirst = firstSaved.tree;
    final Person grandmother = afterFirst.people.firstWhere(
      (Person person) => person.displayName == 'الجدة',
    );
    expect(grandmother.sex, PersonSex.female);
    expect(
      afterFirst
          .parentLinksOfChild(maternalSisterId)
          .where((ParentLink link) => link.establishesBiologicalLineage)
          .map((ParentLink link) => (link.parentId, link.role))
          .toSet(),
      <(PersonId, ParentRole)>{(grandmother.id, ParentRole.mother)},
    );
    expect(
      afterFirst
          .parentLinksOfChild(PersonId('mom'))
          .where((ParentLink link) => link.establishesBiologicalLineage)
          .map((ParentLink link) => link.parentId)
          .toSet(),
      contains(grandmother.id),
    );
    expect(afterFirst.unions, isEmpty);

    final TreeLayout firstLayout = TreeLayout.compute(afterFirst);
    expect(
      firstLayout.primaryOccurrenceOf(maternalSisterId)!.generation,
      firstLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    expect(
      _codes(afterFirst, 'me', maternalSisterId.value),
      contains(RelationCode.maternalAunt),
    );
    expect(
      _codes(afterFirst, maternalSisterId.value, 'me'),
      contains(RelationCode.sistersSon),
    );
    expect(_codes(afterFirst, 'mom', maternalSisterId.value), <RelationCode>[
      RelationCode.maternalSister,
    ]);
    expect(_codes(afterFirst, maternalSisterId.value, 'mom'), <RelationCode>[
      RelationCode.maternalSister,
    ]);
    expect(firstSaved.sharedParentGuidance, isFalse);

    // 2. Add a full sister for mom: grandmother is pinned and father is new.
    final AddPersonSession second = AddPersonSession(
      tree: afterFirst,
      subjectId: PersonId('mom'),
    );
    second.setRelation(AddRelativeKind.fullSister);
    second.setNewPersonName('خالة شقيقة');
    second.setSharedParentNewPerson(ParentRole.father);
    second.setSharedParentNewName(ParentRole.father, 'الجد');
    expect(
      second.plan.pinnedSharedParentIds[ParentRole.mother],
      grandmother.id,
    );
    expect(second.plan.sharedParentSlotFor(ParentRole.mother)!.pinned, isTrue);
    expect(second.plan.canSave, isTrue, reason: '${second.plan.problems}');
    final AddPersonSaved secondSaved =
        second.save(latestTree: afterFirst) as AddPersonSaved;
    final PersonId fullSisterId = secondSaved.createdPersonId!;
    final FamilyTree afterSecond = secondSaved.tree;
    final Person grandfather = afterSecond.people.firstWhere(
      (Person person) => person.displayName == 'الجد',
    );
    expect(grandfather.sex, PersonSex.male);
    expect(afterSecond.unions, isEmpty);
    for (final PersonId childId in <PersonId>[PersonId('mom'), fullSisterId]) {
      expect(
        afterSecond
            .parentLinksOfChild(childId)
            .where((ParentLink link) => link.establishesBiologicalLineage)
            .map((ParentLink link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (grandfather.id, ParentRole.father),
          (grandmother.id, ParentRole.mother),
        },
      );
    }
    final TreeLayout secondLayout = TreeLayout.compute(afterSecond);
    expect(
      secondLayout.primaryOccurrenceOf(fullSisterId)!.generation,
      secondLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    expect(
      secondLayout.primaryOccurrenceOf(maternalSisterId)!.generation,
      secondLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    final List<RelationCode> betweenSisters = _codes(
      afterSecond,
      'mom',
      fullSisterId.value,
    );
    expect(betweenSisters, <RelationCode>[RelationCode.fullSister]);
    expect(_codes(afterSecond, fullSisterId.value, 'mom'), <RelationCode>[
      RelationCode.fullSister,
    ]);
    expect(
      _codes(afterSecond, 'me', fullSisterId.value),
      contains(RelationCode.maternalAunt),
    );
    expect(
      _codes(afterSecond, fullSisterId.value, 'me'),
      contains(RelationCode.sistersSon),
    );
    expect(_codes(afterSecond, 'mom', maternalSisterId.value), <RelationCode>[
      RelationCode.maternalSister,
    ]);
    expect(_codes(afterSecond, maternalSisterId.value, 'mom'), <RelationCode>[
      RelationCode.maternalSister,
    ]);
    // No double label after both shared parents are structurally complete.
    expect(secondSaved.sharedParentGuidance, isFalse);
    expect(secondSaved.sharedParentUnderReview, isFalse);

    // F15: centering on the full sister must still refine the maternal sister
    // through the third-party claims between mom and the maternal sister.
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
    final KinshipEngine finalEngine = KinshipEngine(afterSecond);
    for (final (PersonId center, PersonId target, String expectedLabel)
        in <(PersonId, PersonId, String)>[
          (fullSisterId, maternalSisterId, 'أختي لأمي'),
          (maternalSisterId, fullSisterId, 'أختي لأمي'),
          (PersonId('mom'), maternalSisterId, 'أختي لأمي'),
          (maternalSisterId, PersonId('mom'), 'أختي لأمي'),
        ]) {
      final KinshipResolution resolution = finalEngine.resolve(
        centerId: center,
        targetId: target,
      );
      expect(
        resolution.primaryCode,
        RelationCode.maternalSister,
        reason: '${center.value} -> ${target.value}',
      );
      expect(
        resolution.meanings,
        hasLength(1),
        reason: '${center.value} -> ${target.value}',
      );
      expect(resolution.additionalRelationCount, 0);
      final RelationMeaning meaning = resolution.primary;
      expect(meaning.evidence, isA<SiblingEvidence>());
      final SiblingEvidence evidence = meaning.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[grandmother.id]);
      expect(
        arabic.formatResolution(resolution, tree: afterSecond).primary,
        expectedLabel,
      );
    }
    expect(afterSecond.unions, isEmpty);
  });

  test('new shared parent: all four half-sibling choices show the selected type on the card', () {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
    for (final _SiblingTypeCase c in _typedCases) {
      final FamilyTree base = testTree(
        id: 'f13-new-${c.relation.name}',
        people: <Person>[testPerson('me', sex: PersonSex.male, name: 'أنا')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: base,
        subjectId: PersonId('me'),
      );
      session.setRelation(c.relation);
      session.setNewPersonName('القريب');
      expect(session.plan.requiredSharedParentRoles, <ParentRole>[
        c.sharedRole,
      ]);
      expect(
        session.plan.requiredSharedParentRoles,
        requiredSharedParentRoles(c.kind),
      );
      session.setSharedParentNewPerson(c.sharedRole);
      session.setSharedParentNewName(c.sharedRole, 'الوالد المشترك');
      expect(
        session.plan.canSave,
        isTrue,
        reason: '${c.relation.name}: ${session.plan.problems}',
      );
      final AddPersonSaved saved =
          session.save(latestTree: base) as AddPersonSaved;
      final PersonId targetId = saved.createdPersonId!;
      final Person sharedParent = saved.tree.people.firstWhere(
        (Person person) => person.displayName == 'الوالد المشترك',
      );
      expect(sharedParent.id, isNot(PersonId('me')));
      expect(saved.sharedParentGuidance, isFalse);
      expect(saved.sharedParentUnderReview, isFalse);
      _assertTypedPair(
        tree: saved.tree,
        centerId: PersonId('me'),
        targetId: targetId,
        c: c,
        sharedParentId: sharedParent.id,
        arabic: arabic,
      );
    }
  });

  test('existing target with existing shared parent: all four choices show the selected type', () {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
    for (final _SiblingTypeCase c in _typedCases) {
      final PersonId targetId = PersonId('target');
      final PersonId parentId = PersonId('shared');
      final FamilyTree base = testTree(
        id: 'f13-existing-${c.relation.name}',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أنا'),
          testPerson('target', sex: c.targetSex, name: 'القريب'),
          testPerson(
            'shared',
            sex: c.sharedRole == ParentRole.father
                ? PersonSex.male
                : PersonSex.female,
            name: 'الوالد المشترك',
          ),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: base,
        subjectId: PersonId('me'),
      );
      session.setRelation(c.relation);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(targetId);
      expect(session.plan.missingSharedParentRoles, <ParentRole>[c.sharedRole]);
      session.setSharedParentExisting(c.sharedRole, parentId);
      expect(
        session.plan.canSave,
        isTrue,
        reason: '${c.relation.name}: ${session.plan.problems}',
      );
      final AddPersonSaved saved =
          session.save(latestTree: base) as AddPersonSaved;
      expect(saved.createdPersonId, isNull);
      expect(saved.linkedPersonId, targetId);
      expect(saved.tree.people, hasLength(3));
      expect(saved.tree.personById(targetId)!.sex, c.targetSex);
      expect(saved.sharedParentGuidance, isFalse);
      expect(saved.sharedParentUnderReview, isFalse);
      _assertTypedPair(
        tree: saved.tree,
        centerId: PersonId('me'),
        targetId: targetId,
        c: c,
        sharedParentId: parentId,
        arabic: arabic,
      );
    }
  });

  test('pinned confirmed shared parent: all four choices show the selected type without copying the missing parent', () {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
    for (final _SiblingTypeCase c in _typedCases) {
      final PersonId parentId = PersonId('shared');
      final ParentLink existingLink = c.sharedRole == ParentRole.father
          ? fatherLink('shared', 'me')
          : motherLink('shared', 'me');
      final FamilyTree base = testTree(
        id: 'f13-pinned-${c.relation.name}',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أنا'),
          testPerson(
            'shared',
            sex: c.sharedRole == ParentRole.father
                ? PersonSex.male
                : PersonSex.female,
            name: 'الوالد المشترك',
          ),
        ],
        parentLinks: <ParentLink>[existingLink],
      );
      final AddPersonSession session = AddPersonSession(
        tree: base,
        subjectId: PersonId('me'),
      );
      session.setRelation(c.relation);
      session.setNewPersonName('القريب');
      expect(session.plan.pinnedSharedParentIds[c.sharedRole], parentId);
      expect(session.plan.missingSharedParentRoles, isEmpty);
      expect(
        session.plan.canSave,
        isTrue,
        reason: '${c.relation.name}: ${session.plan.problems}',
      );
      final AddPersonSaved saved =
          session.save(latestTree: base) as AddPersonSaved;
      final PersonId targetId = saved.createdPersonId!;
      expect(saved.sharedParentGuidance, isFalse);
      expect(saved.sharedParentUnderReview, isFalse);
      _assertTypedPair(
        tree: saved.tree,
        centerId: PersonId('me'),
        targetId: targetId,
        c: c,
        sharedParentId: parentId,
        arabic: arabic,
      );
    }
  });

  test('unknown shared parent: all four choices stay declaration-only with the explicit notice and no fake links', () {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
    for (final _SiblingTypeCase c in _typedCases) {
      final FamilyTree base = testTree(
        id: 'f13-unknown-${c.relation.name}',
        people: <Person>[testPerson('me', sex: PersonSex.male, name: 'أنا')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: base,
        subjectId: PersonId('me'),
      );
      session.setRelation(c.relation);
      session.setNewPersonName('القريب');
      session.setSharedParentUnknown(c.sharedRole);
      expect(
        session.plan.canSave,
        isTrue,
        reason: '${c.relation.name}: ${session.plan.problems}',
      );
      final AddPersonSaved saved =
          session.save(latestTree: base) as AddPersonSaved;
      final PersonId targetId = saved.createdPersonId!;
      expect(saved.tree.parentLinks, isEmpty);
      expect(saved.tree.unions, isEmpty);
      expect(saved.sharedParentGuidance, isTrue);
      expect(saved.sharedParentUnderReview, isFalse);
      _expectDeclaredClaimPair(
        tree: saved.tree,
        firstId: PersonId('me'),
        secondId: targetId,
        forward: c.forward,
        reverse: c.reverse,
      );
      final KinshipEngine engine = KinshipEngine(saved.tree);
      _expectDeclarationOnlySibling(
        resolution: engine.resolve(
          centerId: PersonId('me'),
          targetId: targetId,
        ),
        expectedCode: ClaimRules.codeFor(c.forward),
        expectedLabel: c.forwardLabel,
        expectedClaimId: ClaimId('claim-1'),
        arabic: arabic,
        localizations: ar,
      );
      _expectDeclarationOnlySibling(
        resolution: engine.resolve(
          centerId: targetId,
          targetId: PersonId('me'),
        ),
        expectedCode: ClaimRules.codeFor(c.reverse),
        expectedLabel: c.reverseLabel,
        expectedClaimId: ClaimId('claim-2'),
        arabic: arabic,
        localizations: ar,
      );
    }
  });

  test('full sibling with one confirmed parent shows the full type, one meaning and no extra counter', () {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);

    // Full sister with a new shared father and unknown mother.
    final FamilyTree sisterBase = testTree(
      id: 'f13-full-one-parent-sister',
      people: <Person>[testPerson('me', sex: PersonSex.male, name: 'أنا')],
    );
    final AddPersonSession sisterSession = AddPersonSession(
      tree: sisterBase,
      subjectId: PersonId('me'),
    );
    sisterSession.setRelation(AddRelativeKind.fullSister);
    sisterSession.setNewPersonName('خالة شقيقة');
    sisterSession.setSharedParentNewPerson(ParentRole.father);
    sisterSession.setSharedParentNewName(ParentRole.father, 'الأب');
    sisterSession.setSharedParentUnknown(ParentRole.mother);
    expect(
      sisterSession.plan.canSave,
      isTrue,
      reason: '${sisterSession.plan.problems}',
    );
    final AddPersonSaved sisterSaved =
        sisterSession.save(latestTree: sisterBase) as AddPersonSaved;
    final PersonId sisterId = sisterSaved.createdPersonId!;
    final Person father = sisterSaved.tree.people.firstWhere(
      (Person person) => person.displayName == 'الأب',
    );
    _expectSingleSharedParentLink(
      tree: sisterSaved.tree,
      firstId: PersonId('me'),
      secondId: sisterId,
      sharedParentId: father.id,
      role: ParentRole.father,
    );
    _expectDeclaredClaimPair(
      tree: sisterSaved.tree,
      firstId: PersonId('me'),
      secondId: sisterId,
      forward: ClaimRelation.fullSister,
      reverse: ClaimRelation.fullBrother,
    );
    final KinshipEngine sisterEngine = KinshipEngine(sisterSaved.tree);
    _expectRefinedSiblingMeaning(
      resolution: sisterEngine.resolve(
        centerId: PersonId('me'),
        targetId: sisterId,
      ),
      expectedCode: RelationCode.fullSister,
      expectedLabel: 'أختي الشقيقة',
      sharedParentId: father.id,
      expectedClaimId: ClaimId('claim-1'),
      targetId: sisterId,
      arabic: arabic,
    );
    _expectRefinedSiblingMeaning(
      resolution: sisterEngine.resolve(
        centerId: sisterId,
        targetId: PersonId('me'),
      ),
      expectedCode: RelationCode.fullBrother,
      expectedLabel: 'أخي الشقيق',
      sharedParentId: father.id,
      expectedClaimId: ClaimId('claim-2'),
      targetId: PersonId('me'),
      arabic: arabic,
    );

    // Full brother with a new shared mother and unknown father from a female center.
    final FamilyTree brotherBase = testTree(
      id: 'f13-full-one-parent-brother',
      people: <Person>[testPerson('me', sex: PersonSex.female, name: 'أنا')],
    );
    final AddPersonSession brotherSession = AddPersonSession(
      tree: brotherBase,
      subjectId: PersonId('me'),
    );
    brotherSession.setRelation(AddRelativeKind.fullBrother);
    brotherSession.setNewPersonName('أخ شقيق');
    brotherSession.setSharedParentNewPerson(ParentRole.mother);
    brotherSession.setSharedParentNewName(ParentRole.mother, 'الأم');
    brotherSession.setSharedParentUnknown(ParentRole.father);
    expect(
      brotherSession.plan.canSave,
      isTrue,
      reason: '${brotherSession.plan.problems}',
    );
    final AddPersonSaved brotherSaved =
        brotherSession.save(latestTree: brotherBase) as AddPersonSaved;
    final PersonId brotherId = brotherSaved.createdPersonId!;
    final Person mother = brotherSaved.tree.people.firstWhere(
      (Person person) => person.displayName == 'الأم',
    );
    _expectSingleSharedParentLink(
      tree: brotherSaved.tree,
      firstId: PersonId('me'),
      secondId: brotherId,
      sharedParentId: mother.id,
      role: ParentRole.mother,
    );
    _expectDeclaredClaimPair(
      tree: brotherSaved.tree,
      firstId: PersonId('me'),
      secondId: brotherId,
      forward: ClaimRelation.fullBrother,
      reverse: ClaimRelation.fullSister,
    );
    final KinshipEngine brotherEngine = KinshipEngine(brotherSaved.tree);
    _expectRefinedSiblingMeaning(
      resolution: brotherEngine.resolve(
        centerId: PersonId('me'),
        targetId: brotherId,
      ),
      expectedCode: RelationCode.fullBrother,
      expectedLabel: 'أخي الشقيق',
      sharedParentId: mother.id,
      expectedClaimId: ClaimId('claim-1'),
      targetId: brotherId,
      arabic: arabic,
    );
    _expectRefinedSiblingMeaning(
      resolution: brotherEngine.resolve(
        centerId: brotherId,
        targetId: PersonId('me'),
      ),
      expectedCode: RelationCode.fullSister,
      expectedLabel: 'أختي الشقيقة',
      sharedParentId: mother.id,
      expectedClaimId: ClaimId('claim-2'),
      targetId: PersonId('me'),
      arabic: arabic,
    );
  });
}
