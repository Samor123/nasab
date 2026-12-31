import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/features/person/view/person_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: ThemeMode.light,
  home: Scaffold(body: child),
);

FamilyTree _mergedTree() {
  FamilyTree tree = FamilyTree.fromParts(
    id: FamilyTreeId('ui-merge'),
    name: 'شجرة الدمج',
    ownerId: PersonId('sarah1'),
    people: <Person>[
      testPerson('father', sex: PersonSex.male, name: 'الأب'),
      testPerson('mother', sex: PersonSex.female, name: 'الأم'),
      testPerson('sarah1', sex: PersonSex.female, name: 'سارة'),
      testPerson('sarah2', sex: PersonSex.female, name: 'سارة'),
      testPerson('husband', sex: PersonSex.male, name: 'زوج'),
    ],
    parentLinks: <ParentLink>[
      fatherLink('father', 'sarah1'),
      motherLink('mother', 'sarah1'),
      fatherLink('father', 'sarah2'),
      motherLink('mother', 'sarah2'),
    ],
    unions: <UnionPeriod>[testUnion('u1', 'sarah2', 'husband')],
  );
  return (tree.tryMergePeople(
            keepId: PersonId('sarah1'),
            duplicateId: PersonId('sarah2'),
          )
          as FamilyTreeChanged)
      .tree;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('split UI shows merge record, confirms and restores duplicate', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree initial = _mergedTree();
    FamilyTree latest = initial;
    int changes = 0;
    await tester.pumpWidget(
      _wrap(
        PersonProfileScreen(
          initialTree: initial,
          personId: PersonId('sarah1'),
          readLatestTree: () => latest,
          onTreeChanged: (FamilyTree tree) {
            changes++;
            latest = tree;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('person-merge-section')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('person-merge-entry-sarah2')),
      findsOneWidget,
    );
    await _tap(tester, 'person-merge-split-sarah2');
    expect(
      find.byKey(const ValueKey<String>('person-merge-dialog')),
      findsOneWidget,
    );
    await _tap(tester, 'person-merge-cancel');
    expect(changes, 0);
    expect(latest.hasPerson(PersonId('sarah2')), isFalse);

    await _tap(tester, 'person-merge-split-sarah2');
    await _tap(tester, 'person-merge-confirm');
    expect(changes, 1);
    expect(latest.hasPerson(PersonId('sarah2')), isTrue);
    expect(latest.mergeRecords, isEmpty);
  });

  testWidgets('split UI reports rejection in a live error region', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree initial = _mergedTree();
    FamilyTree latest = (initial.tryAddPerson(
              testPerson('sarah2', sex: PersonSex.female, name: 'شخص آخر'),
            )
            as FamilyTreeChanged)
        .tree;
    await tester.pumpWidget(
      _wrap(
        PersonProfileScreen(
          initialTree: initial,
          personId: PersonId('sarah1'),
          readLatestTree: () => latest,
          onTreeChanged: (FamilyTree tree) => latest = tree,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'person-merge-split-sarah2');
    await _tap(tester, 'person-merge-confirm');
    expect(
      find.byKey(const ValueKey<String>('person-merge-error')),
      findsOneWidget,
    );
  });

  testWidgets('split UI renders at 320x640 with 200% text and English LTR', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree latest = _mergedTree();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: _wrap(
          PersonProfileScreen(
            initialTree: latest,
            personId: PersonId('sarah1'),
            readLatestTree: () => latest,
            onTreeChanged: (_) {},
          ),
          locale: const Locale('en'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey<String>('person-merge-section')),
      findsOneWidget,
    );
  });
}
