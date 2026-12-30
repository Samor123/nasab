import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/features/relationships/view/relationships_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';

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

Future<void> _selectKind(WidgetTester tester, AddRelativeKind kind) async {
  const Map<AddRelativeKind, String> direct = <AddRelativeKind, String>{
    AddRelativeKind.father: 'add-direct-kind-father',
    AddRelativeKind.mother: 'add-direct-kind-mother',
    AddRelativeKind.son: 'add-direct-kind-son',
    AddRelativeKind.daughter: 'add-direct-kind-daughter',
    AddRelativeKind.fullBrother: 'add-direct-kind-brother',
    AddRelativeKind.fullSister: 'add-direct-kind-sister',
  };
  final String? directKey = direct[kind];
  if (directKey != null) {
    await _tapKey(tester, directKey);
    return;
  }
  await _tapKey(tester, 'add-relation-other');
  final Finder option = find.byKey(
    ValueKey<String>('add-relative-kind-${kind.name}'),
  );
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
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
  testWidgets(
    'shows owner identity and similar-name cues, then saves a daughter for the exact owner',
    (WidgetTester tester) async {
      final FamilyTree initial = testTree(
        id: 'unknown',
        people: <Person>[
          testPerson('p1', sex: null, name: 'نور'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          testPerson('p3', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p4', sex: PersonSex.male, name: 'أحمد'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('p3', 'p1'),
          fatherLink('p3', 'p2'),
        ],
      );
      FamilyTree latest = initial;
      int changes = 0;
      await tester.pumpWidget(
        _wrap(
          RelationshipsScreen(
            initialTree: initial,
            subjectId: PersonId('p4'),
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
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-subject-name')),
            )
            .data,
        'أحمد',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-subject-id')),
            )
            .data,
        'المعرّف: p4',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-relative-subject-similar'),
              ),
            )
            .data,
        contains('p3'),
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-subject-no-parents')),
        findsOneWidget,
      );

      await _selectKind(tester, AddRelativeKind.daughter);
      await tester.enterText(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        'هدى',
      );
      await tester.pumpAndSettle();
      final String summary = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('add-relative-summary-text')),
          )
          .data!;
      expect(summary, contains('هدى'));
      expect(summary, contains('الابنة'));
      expect(summary, contains('أحمد'));

      await _tapKey(tester, 'add-relative-save');
      expect(changes, 1);
      expect(latest.people, hasLength(5));
      expect(
        latest.parentLinksOfChild(PersonId('p5')).map((link) => link.parentId),
        <PersonId>[PersonId('p4')],
      );
      expect(
        latest.parentLinksOfChild(PersonId('p1')).map((link) => link.parentId),
        <PersonId>[PersonId('p3')],
      );
      expect(latest.parentLinksOfChild(PersonId('p4')), isEmpty);
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-relative-name-field')),
            )
            .controller!
            .text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stops saving without redirect when the pinned owner disappeared',
    (WidgetTester tester) async {
      final FamilyTree initial = testTree(
        id: 'stale',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
        ],
      );
      final FamilyTree stale = FamilyTree.fromParts(
        id: initial.id,
        name: initial.name,
        people: <Person>[initial.people[1]],
      );
      FamilyTree latest = initial;
      int changes = 0;
      await tester.pumpWidget(
        _wrap(
          RelationshipsScreen(
            initialTree: initial,
            subjectId: PersonId('p1'),
            readLatestTree: () => latest,
            onTreeChanged: (FamilyTree tree) {
              changes++;
              latest = tree;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _selectKind(tester, AddRelativeKind.son);
      await tester.enterText(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        'عمر',
      );
      await tester.pumpAndSettle();

      // Simulate another edit removing the pinned owner before save.
      latest = stale;
      await _tapKey(tester, 'add-relative-save');

      expect(changes, 0);
      expect(latest.people.map((person) => person.id), <PersonId>[
        PersonId('p2'),
      ]);
      expect(
        find.byKey(const ValueKey<String>('add-relative-problems')),
        findsOneWidget,
      );
      expect(
        find.text(
          'لم يعد صاحب العلاقة موجودًا في الشجرة؛ توقف التعديل ولم يُعد توجيهه.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-title')),
            )
            .data,
        'أضف قريبًا لـ أحمد',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B05 adds three children and resets the other-parent choice each time',
    (WidgetTester tester) async {
      final FamilyTree initial = testTree(
        id: 'b05',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'جوهرة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      FamilyTree latest = initial;
      await tester.pumpWidget(
        _wrap(
          RelationshipsScreen(
            initialTree: initial,
            subjectId: PersonId('f'),
            readLatestTree: () => latest,
            onTreeChanged: (FamilyTree tree) => latest = tree,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _selectKind(tester, AddRelativeKind.son);

      Future<void> addChild(String name, String? motherId) async {
        await tester.enterText(
          find.byKey(const ValueKey<String>('add-relative-name-field')),
          name,
        );
        await tester.pumpAndSettle();
        if (motherId != null) {
          await _tapKey(tester, 'add-other-parent-existing');
          await _tapKey(tester, 'existing-picker-option-$motherId');
          expect(
            find.byKey(ValueKey<String>('add-other-parent-existing-$motherId')),
            findsOneWidget,
          );
        } else {
          await _tapKey(tester, 'add-other-parent-unknown');
        }
        await _tapKey(tester, 'add-relative-save');
      }

      await addChild('فهد', 'm1');
      expect(latest.people, hasLength(4));
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      // The saved child with a known mother shows the same-parent suggestion.
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-use-m1')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        'لولوة',
      );
      await tester.pumpAndSettle();
      // Typing the next child keeps the suggestion, but does not auto-select.
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      // Choosing a different mother manually clears the suggestion.
      await _tapKey(tester, 'add-other-parent-existing');
      await _tapKey(tester, 'existing-picker-option-m2');
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsNothing,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(latest.people, hasLength(5));
      await addChild('بدر', null);
      expect(latest.people, hasLength(6));
      expect(latest.unions, isEmpty);
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsNothing,
      );
      expect(
        latest
            .parentLinksOfChild(PersonId('p1'))
            .map((link) => (link.parentId.value, link.role))
            .toSet(),
        <(String, ParentRole)>{
          ('f', ParentRole.father),
          ('m1', ParentRole.mother),
        },
      );
      expect(
        latest
            .parentLinksOfChild(PersonId('p2'))
            .map((link) => (link.parentId.value, link.role))
            .toSet(),
        <(String, ParentRole)>{
          ('f', ParentRole.father),
          ('m2', ParentRole.mother),
        },
      );
      expect(
        latest
            .parentLinksOfChild(PersonId('p3'))
            .map((link) => (link.parentId.value, link.role)),
        <(String, ParentRole)>[('f', ParentRole.father)],
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B04 adds a maternal uncle then mother and confirms siblinghood without fake people',
    (WidgetTester tester) async {
      final FamilyTree initial = testTree(
        id: 'b04',
        people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
      );
      FamilyTree latest = initial;
      await tester.pumpWidget(
        _wrap(
          RelationshipsScreen(
            initialTree: initial,
            subjectId: PersonId('p1'),
            readLatestTree: () => latest,
            onTreeChanged: (FamilyTree tree) => latest = tree,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _selectKind(tester, AddRelativeKind.maternalUncle);
      await tester.enterText(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        'سعيد',
      );
      await tester.pumpAndSettle();
      await _tapKey(tester, 'add-relative-save');
      expect(latest.people, hasLength(2));
      expect(latest.parentLinks, isEmpty);
      expect(latest.claims.single.relation, ClaimRelation.maternalUncle);

      await _selectKind(tester, AddRelativeKind.mother);
      await tester.enterText(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        'فاطمة',
      );
      await tester.pumpAndSettle();
      await _tapKey(tester, 'add-relative-save');
      expect(latest.people, hasLength(3));
      expect(latest.parentLinks, hasLength(1));
      expect(
        find.byKey(const ValueKey<String>('add-sibling-suggestion-p2')),
        findsOneWidget,
      );

      await _tapKey(tester, 'add-sibling-confirm-p2');
      expect(latest.people, hasLength(3));
      expect(latest.claims, hasLength(2));
      expect(latest.claims.last.relation, ClaimRelation.brotherUnspecified);
      expect(
        find.byKey(const ValueKey<String>('add-sibling-suggestion-p2')),
        findsNothing,
      );
      expect(find.text('تم تسجيل تأكيد الأخوّة.'), findsOneWidget);
      final KinshipResolution resolution = KinshipEngine(latest)
          .resolve(centerId: PersonId('p1'), targetId: PersonId('p2'));
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.maternalUncle);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'quick-add sheet fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree tree = testTree(
        id: 'narrow',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'عبد الرحمن بن محمد'),
          testPerson('p2', sex: PersonSex.male, name: 'عبد الرحمن بن محمد'),
        ],
        parentLinks: <ParentLink>[fatherLink('p1', 'p2')],
      );
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in const <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              RelationshipsScreen(
                key: ValueKey<String>('${locale.languageCode}-${mode.name}'),
                initialTree: tree,
                subjectId: PersonId('p2'),
                readLatestTree: () => tree,
                onTreeChanged: (_) {},
              ),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _selectKind(tester, AddRelativeKind.son);
          expect(tester.takeException(), isNull);
          await tester.enterText(
            find.byKey(const ValueKey<String>('add-relative-name-field')),
            'اسم طويل جدًا لاختبار الالتفاف',
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'add-target-existing');
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>('add-relative-existing-search-field'),
            ),
            findsOneWidget,
          );
        }
      }
    },
  );
}
