import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/breastfeeding_link.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/features/person/view/person_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

Future<void> _pumpProfile(
  WidgetTester tester,
  FamilyTree initial, {
  required PersonId personId,
  required void Function(FamilyTree) onChanged,
  required FamilyTree? Function() readLatest,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    _wrap(
      PersonProfileScreen(
        initialTree: initial,
        personId: personId,
        readLatestTree: readLatest,
        onTreeChanged: onChanged,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('profile exposes union consummation toggle and persists change', (
    WidgetTester tester,
  ) async {
    final FamilyTree initial = testTree(
      id: 'profile-union',
      people: <Person>[
        testPerson('m', sex: PersonSex.male, name: 'أحمد'),
        testPerson('w', sex: PersonSex.female, name: 'مريم'),
      ],
      unions: <UnionPeriod>[
        testUnion(
          'u1',
          'm',
          'w',
          state: UnionState.contracted,
          consummation: ConsummationStatus.notConsummated,
        ),
      ],
    );
    FamilyTree latest = initial;
    int changes = 0;
    await _pumpProfile(
      tester,
      initial,
      personId: PersonId('m'),
      readLatest: () => latest,
      onChanged: (FamilyTree tree) {
        changes++;
        latest = tree;
      },
    );
    expect(
      find.byKey(const ValueKey<String>('person-profile-unions-section')),
      findsOneWidget,
    );
    final Finder toggle = find.byKey(
      const ValueKey<String>('person-union-consummated-u1'),
    );
    expect(toggle, findsOneWidget);
    expect(tester.widget<CheckboxListTile>(toggle).value, isFalse);
    await _tapKey(tester, 'person-union-consummated-u1');
    expect(changes, 1);
    final UnionPeriod updated = latest.unions.single;
    expect(updated.state, UnionState.current);
    expect(updated.consummation, ConsummationStatus.consummated);
  });

  testWidgets('profile adds and removes a breastfeeding mahram link', (
    WidgetTester tester,
  ) async {
    final FamilyTree initial = testTree(
      id: 'profile-milk',
      people: <Person>[
        testPerson('child', sex: PersonSex.male, name: 'سامي'),
        testPerson('nurse', sex: PersonSex.female, name: 'حليمة'),
        testPerson('nurseHusband', sex: PersonSex.male, name: 'عبدالله'),
      ],
      unions: <UnionPeriod>[
        testUnion(
          'u1',
          'nurse',
          'nurseHusband',
          consummation: ConsummationStatus.consummated,
        ),
      ],
    );
    FamilyTree latest = initial;
    int changes = 0;
    await _pumpProfile(
      tester,
      initial,
      personId: PersonId('child'),
      readLatest: () => latest,
      onChanged: (FamilyTree tree) {
        changes++;
        latest = tree;
      },
    );
    expect(
      find.byKey(const ValueKey<String>('person-breastfeeding-section')),
      findsOneWidget,
    );
    await _tapKey(tester, 'person-breastfeeding-add');
    expect(
      find.byKey(const ValueKey<String>('person-breastfeeding-dialog')),
      findsOneWidget,
    );
    await _tapKey(tester, 'person-breastfeeding-nurse-nurse');
    await _tapKey(tester, 'person-breastfeeding-husband-nurseHusband');
    await _tapKey(tester, 'person-breastfeeding-confirm');
    expect(changes, 1);
    expect(latest.breastfeedingLinks, hasLength(1));
    final BreastfeedingLink link = latest.breastfeedingLinks.single;
    expect(link.childId, PersonId('child'));
    expect(link.wetNurseId, PersonId('nurse'));
    expect(link.wetNurseHusbandId, PersonId('nurseHusband'));
    expect(
      find.byKey(
        const ValueKey<String>('person-breastfeeding-remove-child-nurse'),
      ),
      findsOneWidget,
    );
    await _tapKey(tester, 'person-breastfeeding-remove-child-nurse');
    expect(latest.breastfeedingLinks, isEmpty);
  });
}
