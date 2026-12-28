import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/link_kind.dart';

void main() {
  test('FamilyLinkKind has the five link kinds', () {
    expect(FamilyLinkKind.values, hasLength(5));
    expect(FamilyLinkKind.values, contains(FamilyLinkKind.parental));
    expect(FamilyLinkKind.values, contains(FamilyLinkKind.union));
    expect(FamilyLinkKind.values, contains(FamilyLinkKind.breastfeeding));
    expect(FamilyLinkKind.values, contains(FamilyLinkKind.foster));
    expect(FamilyLinkKind.values, contains(FamilyLinkKind.claim));
  });
}
