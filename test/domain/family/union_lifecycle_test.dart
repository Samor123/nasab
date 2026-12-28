import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/union_period.dart';

void main() {
  test('UnionState covers the six lifecycle states', () {
    for (final name in <String>[
      'contracted',
      'current',
      'revocablyDivorced',
      'irrevocablyDivorced',
      'waitingPeriod',
      'widowed',
    ]) {
      expect(
        UnionState.values.map((e) => e.name),
        contains(name),
      );
    }
  });
}