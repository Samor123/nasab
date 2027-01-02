import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/l03_layout_fixtures.dart';

void main() {
  test(
    'sibling age cycle breaks are counted per conflicting component only',
    () {
      expect(LayoutStats.empty.siblingOrderCycleBreaks, 0);

      final TreeLayout normal = TreeLayout.compute(l03NormalSiblingAgeTree());
      expect(normal.stats.siblingOrderCycleBreaks, 0);
      expect(normal.stats.hardConstraintViolations, 0);

      final TreeLayout conflictOnly = TreeLayout.compute(
        l03SisterAgeConflictTree(includeOtherComponent: false),
      );
      expect(conflictOnly.stats.siblingOrderCycleBreaks, 1);
      expect(conflictOnly.stats.hardConstraintViolations, 0);

      final TreeLayout combined = TreeLayout.compute(
        l03SisterAgeConflictTree(),
      );
      expect(combined.stats.siblingOrderCycleBreaks, 1);
      expect(combined.stats.hardConstraintViolations, 0);
    },
  );
}
