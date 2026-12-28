import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/person/view/person_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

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

FamilyTree _tree({String id = 'profile-screen'}) => FamilyTree.fromParts(
  id: FamilyTreeId(id),
  name: 'شجرة تجريبية',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'أحمد'),
    Person(id: PersonId('p2'), displayName: 'فاطمة', sex: PersonSex.female),
  ],
);

Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterKey(WidgetTester tester, String key, String text) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'saves partial approximate dates, fields and synthetic photo without inferring sex',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = _tree();
      FamilyTree latest = initial;
      int changes = 0;
      await tester.pumpWidget(
        _wrap(
          PersonProfileScreen(
            initialTree: initial,
            personId: PersonId('p1'),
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
        find.byKey(const ValueKey<String>('person-profile-sheet')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-title')),
            )
            .data,
        'ملف أحمد',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-id')),
            )
            .data,
        'المعرّف: p1',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('person-profile-name-field')),
            )
            .controller!
            .text,
        'أحمد',
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('person-profile-sex-unknown')),
            )
            .selected,
        isTrue,
      );

      await _enterKey(tester, 'person-profile-name-field', 'فاطمة');
      await _tapKey(tester, 'person-profile-life-alive');
      await _tapKey(tester, 'person-profile-birth-none');
      await _tapKey(tester, 'person-profile-birth-calendar-hijri');
      await _tapKey(tester, 'person-profile-birth-precision-day');
      await _enterKey(tester, 'person-profile-birth-year-field', '١٣٧٠');
      await _enterKey(tester, 'person-profile-birth-month-field', '٩');
      await _enterKey(tester, 'person-profile-birth-day-field', '١');
      await _tapKey(tester, 'person-profile-birth-approximate');
      await _enterKey(
        tester,
        'person-profile-birth-raw-field',
        'أوائل الخمسينيات',
      );
      await _tapKey(tester, 'person-profile-death-none');
      await _enterKey(tester, 'person-profile-death-year-field', '٢٠٢٠');
      await _enterKey(tester, 'person-profile-birth-place-field', 'جدة');
      await _enterKey(tester, 'person-profile-death-place-field', 'مكة');
      await _enterKey(tester, 'person-profile-occupation-field', 'معلمة');
      await _enterKey(tester, 'person-profile-education-field', 'جامعية');
      await _enterKey(tester, 'person-profile-residence-field', 'الرياض');
      await _enterKey(tester, 'person-profile-bio-field', 'سيرة مختصرة');
      await _enterKey(tester, 'person-profile-notes-field', 'ملاحظة');
      await _tapKey(tester, 'person-profile-photo-set');
      expect(
        find.byKey(const ValueKey<String>('person-avatar-photo-p1')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await _tapKey(tester, 'person-profile-save');
      expect(changes, 1);
      expect(latest.id, initial.id);
      expect(latest.people, hasLength(2));
      expect(
        latest.personById(PersonId('p2')),
        initial.personById(PersonId('p2')),
      );
      final Person saved = latest.personById(PersonId('p1'))!;
      expect(saved.displayName, 'فاطمة');
      expect(saved.sex, isNull);
      expect(saved.lifeStatus, PersonLifeStatus.alive);
      expect(
        saved.birthDate,
        PartialDate.day(
          1370,
          9,
          1,
          calendar: CalendarSystem.hijri,
          isApproximate: true,
          rawValue: 'أوائل الخمسينيات',
        ),
      );
      expect(saved.deathDate, PartialDate.year(2020));
      expect(saved.birthPlace, 'جدة');
      expect(saved.deathPlace, 'مكة');
      expect(saved.occupation, 'معلمة');
      expect(saved.education, 'جامعية');
      expect(saved.residence, 'الرياض');
      expect(saved.bio, 'سيرة مختصرة');
      expect(saved.notes, 'ملاحظة');
      expect(saved.photoRef, 'synthetic-photo');
      expect(
        find.byKey(const ValueKey<String>('person-profile-saved')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-profile-sheet')),
        findsOneWidget,
      );
      expect(find.textContaining('أوائل الخمسينيات'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('person-profile-problems')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reports reversed dates and missing approximate raw input before saving',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = _tree();
      FamilyTree latest = initial;
      int changes = 0;
      await tester.pumpWidget(
        _wrap(
          PersonProfileScreen(
            initialTree: initial,
            personId: PersonId('p1'),
            readLatestTree: () => latest,
            onTreeChanged: (FamilyTree tree) {
              changes++;
              latest = tree;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tapKey(tester, 'person-profile-birth-none');
      await _enterKey(tester, 'person-profile-birth-year-field', '2000');
      await _tapKey(tester, 'person-profile-death-none');
      await _enterKey(tester, 'person-profile-death-year-field', '1990');
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 0);
      expect(latest, same(initial));
      expect(find.textContaining('يسبق'), findsOneWidget);

      await _enterKey(tester, 'person-profile-death-year-field', '2010');
      await _tapKey(tester, 'person-profile-birth-approximate');
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 0);
      expect(
        find.text('أدخل القيمة الأصلية للتاريخ التقريبي للميلاد.'),
        findsOneWidget,
      );

      await _enterKey(tester, 'person-profile-name-field', '   ');
      await _enterKey(
        tester,
        'person-profile-birth-raw-field',
        '  أوائل الثمانينيات  ',
      );
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 0);
      expect(find.text('أدخل اسمًا معروضًا.'), findsOneWidget);

      await _enterKey(tester, 'person-profile-name-field', 'أحمد');
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 1);
      final Person saved = latest.personById(PersonId('p1'))!;
      expect(saved.birthDate!.rawValue, '  أوائل الثمانينيات  ');
      expect(saved.birthDate!.isApproximate, isTrue);
      expect(saved.birthDate!.year, 2000);
      expect(saved.deathDate, PartialDate.year(2010));
      expect(
        find.byKey(const ValueKey<String>('person-profile-problems')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('person-profile-saved')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'stops without redirect when the pinned person or tree disappeared',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = _tree(id: 'pinned');
      FamilyTree? latest = initial;
      int changes = 0;
      await tester.pumpWidget(
        _wrap(
          PersonProfileScreen(
            initialTree: initial,
            personId: PersonId('p1'),
            readLatestTree: () => latest,
            onTreeChanged: (FamilyTree tree) {
              changes++;
              latest = tree;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _enterKey(tester, 'person-profile-name-field', 'اسم معدّل');
      latest = FamilyTree.fromParts(
        id: initial.id,
        name: initial.name,
        ownerId: PersonId('p2'),
        people: <Person>[initial.personById(PersonId('p2'))!],
      );
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 0);
      expect(
        find.text('الشخص لم يعد في الشجرة؛ توقف التعديل ولم يُعد توجيهه.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-title')),
            )
            .data,
        contains('اسم معدّل'),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-id')),
            )
            .data,
        'المعرّف: p1',
      );

      latest = null;
      await _tapKey(tester, 'person-profile-save');
      expect(changes, 0);
      expect(
        find.text('تغيّرت هوية الشجرة؛ أعد فتح ملف الفرد.'),
        findsOneWidget,
      );
      expect(
        find.text('الشخص لم يعد في الشجرة؛ توقف التعديل ولم يُعد توجيهه.'),
        findsNothing,
      );
    },
  );

  testWidgets('close does not save and invokes the explicit close callback', (
    WidgetTester tester,
  ) async {
    final FamilyTree initial = _tree();
    int closed = 0;
    int changes = 0;
    await tester.pumpWidget(
      _wrap(
        PersonProfileScreen(
          initialTree: initial,
          personId: PersonId('p1'),
          readLatestTree: () => initial,
          onTreeChanged: (_) => changes++,
          onClose: () => closed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _enterKey(tester, 'person-profile-name-field', 'تغيير غير محفوظ');
    await _tapKey(tester, 'person-profile-close');
    expect(closed, 1);
    expect(changes, 0);
  });

  testWidgets(
    'fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('narrow'),
        name: 'narrow',
        ownerId: PersonId('p1'),
        people: <Person>[
          Person(
            id: PersonId('p1'),
            displayName: 'عبد الرحمن بن محمد الطويل',
            birthDate: PartialDate.year(
              1950,
              isApproximate: true,
              rawValue: 'أوائل الخمسينيات',
            ),
          ),
        ],
      );
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in const <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              PersonProfileScreen(
                key: ValueKey<String>('${locale.languageCode}-${mode.name}'),
                initialTree: tree,
                personId: PersonId('p1'),
                readLatestTree: () => tree,
                onTreeChanged: (_) {},
              ),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'person-profile-birth-precision-day');
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'person-profile-death-none');
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'person-profile-photo-set');
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'person-profile-save');
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('person-profile-problems')),
            findsOneWidget,
          );
        }
      }
    },
  );
}
