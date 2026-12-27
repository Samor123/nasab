import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  group('ClaimId', () {
    test('is a validated value object', () {
      expect(ClaimId('c1'), ClaimId('c1'));
      expect(ClaimId('c1').hashCode, ClaimId('c1').hashCode);
      expect(ClaimId('c1'), isNot(ClaimId('c2')));
      expect(ClaimId('c1').value, 'c1');
      expect(ClaimId('c1').toString(), 'ClaimId(c1)');
      expect(() => ClaimId(''), throwsArgumentError);
      expect(() => ClaimId('   '), throwsArgumentError);
      expect(() => ClaimId(' c1'), throwsArgumentError);
      expect(() => ClaimId('c1 '), throwsArgumentError);
    });
  });

  group('RelationClaim', () {
    test('keeps perspective, provenance and verification state as a value', () {
      RelationClaim claim = RelationClaim(
        id: ClaimId('c1'),
        subjectId: PersonId('p1'),
        relativeId: PersonId('p2'),
        relation: ClaimRelation.maternalUncle,
        source: ClaimSource.imported,
        status: ClaimStatus.needsConfirmation,
      );
      expect(claim.id, ClaimId('c1'));
      expect(claim.subjectId, PersonId('p1'));
      expect(claim.relativeId, PersonId('p2'));
      expect(claim.relation, ClaimRelation.maternalUncle);
      expect(claim.source, ClaimSource.imported);
      expect(claim.status, ClaimStatus.needsConfirmation);
      expect(
        claim,
        RelationClaim(
          id: ClaimId('c1'),
          subjectId: PersonId('p1'),
          relativeId: PersonId('p2'),
          relation: ClaimRelation.maternalUncle,
          source: ClaimSource.imported,
          status: ClaimStatus.needsConfirmation,
        ),
      );
      expect(
        claim.hashCode,
        RelationClaim(
          id: ClaimId('c1'),
          subjectId: PersonId('p1'),
          relativeId: PersonId('p2'),
          relation: ClaimRelation.maternalUncle,
          source: ClaimSource.imported,
          status: ClaimStatus.needsConfirmation,
        ).hashCode,
      );
      expect(claim.toString(), contains('maternalUncle'));
      expect(claim.toString(), contains('c1'));
    });

    test('defaults to a user-entered declared claim', () {
      RelationClaim claim = RelationClaim(
        id: ClaimId('c1'),
        subjectId: PersonId('p1'),
        relativeId: PersonId('p2'),
        relation: ClaimRelation.siblingUnspecified,
      );
      expect(claim.source, ClaimSource.userEntered);
      expect(claim.status, ClaimStatus.declared);
      expect(claim, isNot(claim.copyWith(source: ClaimSource.imported)));
      expect(
        claim.copyWith(source: ClaimSource.imported).status,
        ClaimStatus.declared,
      );
    });

    test(
      'copyWith rewrites every mutable claim field after reconciliation',
      () {
        RelationClaim claim = RelationClaim(
          id: ClaimId('c1'),
          subjectId: PersonId('p1'),
          relativeId: PersonId('p2'),
          relation: ClaimRelation.fullBrother,
        );
        final RelationClaim updated = claim.copyWith(
          subjectId: PersonId('p9'),
          relativeId: PersonId('p8'),
          relation: ClaimRelation.paternalUncle,
          source: ClaimSource.imported,
          status: ClaimStatus.underReview,
        );
        expect(updated.id, ClaimId('c1'));
        expect(updated.subjectId, PersonId('p9'));
        expect(updated.relativeId, PersonId('p8'));
        expect(updated.relation, ClaimRelation.paternalUncle);
        expect(updated.source, ClaimSource.imported);
        expect(updated.status, ClaimStatus.underReview);
        expect(claim.subjectId, PersonId('p1'));
        expect(claim.status, ClaimStatus.declared);
      },
    );

    test('covers all claim relations, sources and statuses', () {
      expect(ClaimRelation.values, hasLength(18));
      expect(ClaimRelation.values.toSet(), hasLength(18));
      expect(ClaimRelation.values, <ClaimRelation>[
        ClaimRelation.fullBrother,
        ClaimRelation.fullSister,
        ClaimRelation.fullSiblingUnspecified,
        ClaimRelation.paternalBrother,
        ClaimRelation.paternalSister,
        ClaimRelation.paternalSiblingUnspecified,
        ClaimRelation.maternalBrother,
        ClaimRelation.maternalSister,
        ClaimRelation.maternalSiblingUnspecified,
        ClaimRelation.brotherUnspecified,
        ClaimRelation.sisterUnspecified,
        ClaimRelation.siblingUnspecified,
        ClaimRelation.paternalUncle,
        ClaimRelation.paternalAunt,
        ClaimRelation.fatherSiblingUnspecified,
        ClaimRelation.maternalUncle,
        ClaimRelation.maternalAunt,
        ClaimRelation.motherSiblingUnspecified,
      ]);
      expect(
        ClaimSource.values.map((ClaimSource source) => source.name).toList(),
        <String>['userEntered', 'imported'],
      );
      expect(
        ClaimStatus.values.map((ClaimStatus status) => status.name).toList(),
        <String>['declared', 'verified', 'underReview', 'needsConfirmation'],
      );
    });
  });
}
