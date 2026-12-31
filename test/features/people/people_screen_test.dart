import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/people/view/people_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: Scaffold(body: child),
  );
}

ParentLink _link(
  String parent,
  String child, {
  ParentRole role = ParentRole.father,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parent),
  childId: PersonId(child),
  role: role,
  type: ParentLinkType.biological,
  status: status,
);

FamilyTree _directoryTree() => FamilyTree.fromParts(
  id: FamilyTreeId('people-screen'),
  name: 'people screen',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
    Person(id: PersonId('p2'), displayName: 'احمد', sex: PersonSex.male),
    Person(id: PersonId('p3'), displayName: 'فاطمة', sex: PersonSex.female),
    Person(id: PersonId('p4'), displayName: 'محمد', sex: PersonSex.male),
    Person(id: PersonId('p5'), displayName: 'منفصل'),
    Person(id: PersonId('p6'), displayName: 'هدى', sex: PersonSex.female),
    Person(id: PersonId('p7'), displayName: 'خالد', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    _link('p4', 'p1'),
    _link('p3', 'p1', role: ParentRole.mother),
    _link('p4', 'p2', status: ParentLinkStatus.provisional),
    _link('p6', 'p5', role: ParentRole.mother),
  ],
  duplicateSuspicions: <DuplicateSuspicion>[
    DuplicateSuspicion(
      id: SuspicionId('s1'),
      firstPersonId: PersonId('p1'),
      secondPersonId: PersonId('p2'),
    ),
  ],
);

String _descendantText(WidgetTester tester, String key) {
  final Finder text = find.descendant(
    of: find.byKey(ValueKey<String>(key)),
    matching: find.byType(Text),
  );
  return tester.widget<Text>(text.first).data ?? '';
}

PerspectiveSnapshot _snapshot(FamilyTree tree, String centerId) {
  return const PerspectiveComputer().compute(
    tree,
    PerspectiveRequest(
      treeId: tree.id,
      restoreGeneration: 0,
      dataRevision: 0,
      centerId: PersonId(centerId),
      requestSequence: 1,
    ),
  );
}

void main() {
  testWidgets(
    'lists every person by identity with cues, separated badges and tolerant search',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree tree = _directoryTree();
      final List<PersonId> opened = <PersonId>[];
      await tester.pumpWidget(
        _wrap(
          PeopleScreen(
            tree: tree,
            centerId: PersonId('p1'),
            snapshot: _snapshot(tree, 'p1'),
            hiddenPersonIds: <PersonId>{PersonId('p6')},
            onOpenPerson: opened.add,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('page-people')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('page-title-people')),
        findsOneWidget,
      );
      expect(find.text('أفراد العائلة'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('people-total-count')),
            )
            .data,
        'إجمالي الأفراد: ٧',
      );
      expect(_descendantText(tester, 'people-separated-count'), 'المنفصلون: ٣');
      expect(
        find.byKey(const ValueKey<String>('people-results-count')),
        findsNothing,
      );

      for (final String id in <String>[
        'p1',
        'p2',
        'p3',
        'p4',
        'p5',
        'p6',
        'p7',
      ]) {
        expect(
          find.byKey(ValueKey<String>('person-row-$id')),
          findsOneWidget,
          reason: id,
        );
      }
      final AppCard centerRow = tester.widget<AppCard>(
        find.byKey(const ValueKey<String>('person-row-p1')),
      );
      final AppCard regularRow = tester.widget<AppCard>(
        find.byKey(const ValueKey<String>('person-row-p2')),
      );
      expect(
        centerRow.side,
        BorderSide(color: AppTheme.light.colorScheme.primary, width: 2),
      );
      expect(
        regularRow.side,
        const BorderSide(color: Color(0xFFE2D8C4), width: 2),
      );
      expect(find.text('المعرّف: p1'), findsOneWidget);
      expect(find.text('المعرّف: p2'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('person-similar-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-similar-p2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-similar-p3')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-duplicate-p1')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('person-row-duplicate-note-p1'),
              ),
            )
            .data,
        'اشتباه تشابه مع: احمد',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-father-p1')),
            )
            .data,
        'الأب: محمد',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-mother-p1')),
            )
            .data,
        'الأم: فاطمة',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-father-p2')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-relation-p4')),
            )
            .data,
        'القرابة من المركز: أبي',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-relation-p3')),
            )
            .data,
        'القرابة من المركز: أمي',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-relation-p7')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p5')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p6')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p7')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-collapsed-p6')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-collapsed-p5')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-center-p1')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey<String>('person-row-tap-p2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('person-row-tap-p5')));
      await tester.pump();
      expect(opened, <PersonId>[PersonId('p2'), PersonId('p5')]);

      await tester.enterText(
        find.byKey(const ValueKey<String>('people-search-field')),
        'احمد',
      );
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('people-results-count')),
            )
            .data,
        'النتائج: ٢',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p2')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('person-row-p3')), findsNothing);
      expect(_descendantText(tester, 'people-separated-count'), 'المنفصلون: ٣');

      await tester.enterText(
        find.byKey(const ValueKey<String>('people-search-field')),
        'فاطمه',
      );
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('people-results-count')),
            )
            .data,
        'النتائج: ١',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p3')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('person-row-p1')), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey<String>('people-search-field')),
        'لا يوجد',
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('people-no-results')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('person-row-p1')), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('people-search-clear')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('people-results-count')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('people-search-clear')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p7')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows an empty state without inventing rows', (
    WidgetTester tester,
  ) async {
    final FamilyTree empty = FamilyTree.create(
      id: FamilyTreeId('empty'),
      name: 'empty',
    );
    await tester.pumpWidget(_wrap(PeopleScreen(tree: empty)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('page-people')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('people-empty')), findsOneWidget);
    expect(find.text('لا يوجد أفراد في هذه الشجرة بعد.'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('people-total-count')),
          )
          .data,
      'إجمالي الأفراد: ٠',
    );
    expect(
      find.byKey(const ValueKey<String>('people-separated-count')),
      findsNothing,
    );
    expect(find.byType(AppCard), findsNothing);
  });

  testWidgets(
    'fits long similar names in both languages and themes on a narrow screen at 200% text',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const String longName = 'عبد الرحمن بن محمد بن عبد الله الأحمد الكبير';
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('narrow'),
        name: 'narrow',
        ownerId: PersonId('p1'),
        people: <Person>[
          for (int index = 1; index <= 10; index++)
            Person(
              id: PersonId('p$index'),
              displayName: index <= 2 ? longName : 'اسم طويل رقم $index',
            ),
        ],
        duplicateSuspicions: <DuplicateSuspicion>[
          DuplicateSuspicion(
            id: SuspicionId('s1'),
            firstPersonId: PersonId('p1'),
            secondPersonId: PersonId('p2'),
          ),
        ],
      );
      int pumpCount = 0;
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode themeMode in const <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          pumpCount++;
          await tester.pumpWidget(
            _wrap(
              PeopleScreen(
                key: ValueKey<String>('narrow-$pumpCount'),
                tree: tree,
              ),
              locale: locale,
              themeMode: themeMode,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('page-people')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull, reason: '$locale $themeMode');
          final Finder scrollable = find
              .descendant(
                of: find.byKey(const ValueKey<String>('page-people')),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('person-row-p1')),
            200,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('person-similar-p1')),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('person-row-p10')),
            240,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('person-row-p10')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull, reason: '$locale $themeMode');
        }
      }
    },
  );
}
