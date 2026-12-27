import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';

void main() {
  group('OccurrenceId', () {
    test('compares by value and rejects blank or padded identifiers', () {
      final OccurrenceId first = OccurrenceId('occ:0');
      final OccurrenceId same = OccurrenceId('occ:0');
      final OccurrenceId other = OccurrenceId('occ:1');

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
      expect(first.toString(), 'OccurrenceId(occ:0)');
      expect(() => OccurrenceId(''), throwsArgumentError);
      expect(() => OccurrenceId('   '), throwsArgumentError);
      expect(() => OccurrenceId(' occ:0'), throwsArgumentError);
      expect(() => OccurrenceId('occ:0 '), throwsArgumentError);
    });
  });

  group('LayoutPoint', () {
    test('is a finite value object', () {
      const LayoutPoint point = LayoutPoint(12.5, 4);
      const LayoutPoint same = LayoutPoint(12.5, 4);

      expect(point, same);
      expect(point.hashCode, same.hashCode);
      expect(point.isFinite, isTrue);
      expect(LayoutPoint(double.nan, 0).isFinite, isFalse);
      expect(LayoutPoint(0, double.infinity).isFinite, isFalse);
      expect(point.toString(), 'LayoutPoint(12.5, 4.0)');
    });
  });

  group('LayoutRect', () {
    test('exposes edges, centres and bounds helpers', () {
      const LayoutRect rect = LayoutRect(
        left: 10,
        top: 20,
        width: 100,
        height: 50,
      );

      expect(rect.right, 110);
      expect(rect.bottom, 70);
      expect(rect.centerX, 60);
      expect(rect.centerY, 45);
      expect(rect.center, const LayoutPoint(60, 45));
      expect(rect.topCenter, const LayoutPoint(60, 20));
      expect(rect.bottomCenter, const LayoutPoint(60, 70));
      expect(rect.leftCenter, const LayoutPoint(10, 45));
      expect(rect.rightCenter, const LayoutPoint(110, 45));
      expect(
        rect.inflate(5),
        const LayoutRect(left: 5, top: 15, width: 110, height: 60),
      );
      expect(rect.toString(), 'LayoutRect(10.0, 20.0, 100.0 x 50.0)');
    });

    test('detects interior overlap but not edge or corner touching', () {
      const LayoutRect base = LayoutRect(
        left: 0,
        top: 0,
        width: 10,
        height: 10,
      );

      expect(
        base.overlaps(const LayoutRect(left: 5, top: 5, width: 10, height: 10)),
        isTrue,
      );
      expect(
        base.overlaps(const LayoutRect(left: 0, top: 0, width: 10, height: 10)),
        isTrue,
      );
      expect(
        base.overlaps(const LayoutRect(left: 10, top: 0, width: 5, height: 10)),
        isFalse,
      );
      expect(
        base.overlaps(const LayoutRect(left: 10, top: 10, width: 5, height: 5)),
        isFalse,
      );
      expect(
        base.overlaps(
          const LayoutRect(left: -10, top: 0, width: 5, height: 10),
        ),
        isFalse,
      );
    });

    test('contains boundary points and supports value equality', () {
      const LayoutRect rect = LayoutRect(
        left: 0,
        top: 0,
        width: 20,
        height: 10,
      );
      const LayoutRect same = LayoutRect(
        left: 0,
        top: 0,
        width: 20,
        height: 10,
      );

      expect(rect.containsPoint(const LayoutPoint(0, 0)), isTrue);
      expect(rect.containsPoint(const LayoutPoint(20, 10)), isTrue);
      expect(rect.containsPoint(const LayoutPoint(10, 5)), isTrue);
      expect(rect.containsPoint(const LayoutPoint(-0.1, 5)), isFalse);
      expect(rect, same);
      expect(rect.hashCode, same.hashCode);
    });
  });

  group('NodePosition', () {
    test('holds occurrence identity, generation and bounds by value', () {
      final NodePosition node = NodePosition(
        occurrenceId: OccurrenceId('occ:0'),
        personId: PersonId('p1'),
        generation: 2,
        bounds: const LayoutRect(left: 24, top: 48, width: 148, height: 88),
        isPrimary: true,
      );
      final NodePosition same = NodePosition(
        occurrenceId: OccurrenceId('occ:0'),
        personId: PersonId('p1'),
        generation: 2,
        bounds: const LayoutRect(left: 24, top: 48, width: 148, height: 88),
        isPrimary: true,
      );
      final NodePosition repeated = NodePosition(
        occurrenceId: OccurrenceId('occ:1'),
        personId: PersonId('p1'),
        generation: 2,
        bounds: const LayoutRect(left: 200, top: 48, width: 148, height: 88),
        isPrimary: false,
      );

      expect(node, same);
      expect(node.hashCode, same.hashCode);
      expect(node, isNot(repeated));
      expect(node.isPrimary, isTrue);
      expect(repeated.isPrimary, isFalse);
      expect(node.toString(), contains('primary'));
    });

    test('rejects negative generations and non-finite bounds', () {
      expect(
        () => NodePosition(
          occurrenceId: OccurrenceId('occ:0'),
          personId: PersonId('p1'),
          generation: -1,
          bounds: const LayoutRect(left: 0, top: 0, width: 10, height: 10),
          isPrimary: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => NodePosition(
          occurrenceId: OccurrenceId('occ:0'),
          personId: PersonId('p1'),
          generation: 0,
          bounds: LayoutRect(left: double.nan, top: 0, width: 10, height: 10),
          isPrimary: true,
        ),
        throwsArgumentError,
      );
    });
  });
}
