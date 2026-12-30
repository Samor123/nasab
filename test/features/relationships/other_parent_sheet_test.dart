import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/features/relationships/view/relationships_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';

class _HostHandle {
  _HostHandle(this.latest);

  FamilyTree latest;
  int changes = 0;
}

Future<_HostHandle> _openSheet(
  WidgetTester tester, {
  required FamilyTree tree,
  required PersonId? subjectId,
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  double viewInsetsBottom = 0,
}) async {
  final _HostHandle handle = _HostHandle(tree);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData data = MediaQuery.of(context);
        return MediaQuery(
          data: data.copyWith(
            viewInsets: EdgeInsets.only(bottom: viewInsetsBottom),
          ),
          child: child!,
        );
      },
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            return Center(
              child: ElevatedButton(
                key: const ValueKey<String>('open-sheet'),
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    isDismissible: false,
                    enableDrag: false,
                    builder: (BuildContext sheetContext) {
                      return SizedBox(
                        height: MediaQuery.sizeOf(sheetContext).height * 0.92,
                        child: RelationshipsScreen(
                          initialTree: tree,
                          subjectId: subjectId,
                          readLatestTree: () => handle.latest,
                          onTreeChanged: (FamilyTree edited) {
                            handle.changes++;
                            handle.latest = edited;
                          },
                        ),
                      );
                    },
                  );
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-sheet')));
  await tester.pumpAndSettle();
  return handle;
}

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

Future<void> _selectOtherKind(WidgetTester tester, AddRelativeKind kind) async {
  await _tapKey(tester, 'add-relation-other');
  final Finder option = find.byKey(
    ValueKey<String>('add-relative-kind-${kind.name}'),
  );
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Future<void> _closeSheet(WidgetTester tester) async {
  await _tapKey(tester, 'add-relative-close');
  final Finder discard = find.byKey(
    const ValueKey<String>('add-person-discard'),
  );
  if (discard.evaluate().isNotEmpty) {
    await _tapKey(tester, 'add-person-discard');
  }
}

Text _textByKey(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey<String>(key)));

String _summaryLine(WidgetTester tester, String key) =>
    _textByKey(tester, key).data ?? '';

List<String> _childParentIds(FamilyTree tree, PersonId childId) {
  final List<String> links = tree
      .parentLinksOfChild(childId)
      .map((ParentLink link) => '${link.parentId.value}:${link.role.name}')
      .toList(growable: false);
  links.sort();
  return links;
}

void main() {
  testWidgets(
    'child relation orders other parent before child name, titles by center sex, and blocks unknown center sex',
    (WidgetTester tester) async {
      final FamilyTree maleTree = testTree(
        id: 'f10-order-male',
        people: <Person>[testPerson('f', sex: PersonSex.male, name: 'سالم')],
      );
      final _HostHandle maleHandle = await _openSheet(
        tester,
        tree: maleTree,
        subjectId: PersonId('f'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      expect(_textByKey(tester, 'add-other-parent-title').data, 'الأم');
      final double sectionTop = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-other-parent-section')),
          )
          .dy;
      final double nameTop = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-relative-name-field')),
          )
          .dy;
      expect(sectionTop, lessThan(nameTop));
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      expect(maleHandle.changes, 0);
      await _closeSheet(tester);

      final FamilyTree femaleTree = testTree(
        id: 'f10-order-female',
        people: <Person>[
          testPerson('f', sex: PersonSex.female, name: 'مريم'),
          testPerson('m', sex: PersonSex.male, name: 'أحمد'),
        ],
      );
      await _openSheet(tester, tree: femaleTree, subjectId: PersonId('f'));
      await _tapKey(tester, 'add-direct-kind-daughter');
      expect(_textByKey(tester, 'add-other-parent-title').data, 'الأب');
      await _tapKey(tester, 'add-other-parent-existing');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsOneWidget,
      );
      expect(
        _textByKey(tester, 'existing-person-picker-title').data,
        'اختر الأب',
      );
      expect(
        _textByKey(tester, 'existing-picker-required-sex-hint').data,
        contains('ذكر'),
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-m')),
        findsOneWidget,
      );
      await _tapKey(tester, 'existing-picker-close');
      await _closeSheet(tester);

      final FamilyTree unknownTree = testTree(
        id: 'f10-order-unknown',
        people: <Person>[testPerson('u', sex: null, name: 'نور')],
      );
      await _openSheet(tester, tree: unknownTree, subjectId: PersonId('u'));
      await _tapKey(tester, 'add-direct-kind-son');
      expect(_textByKey(tester, 'add-other-parent-title').data, 'الوالد الآخر');
      expect(
        find.text('لا يمكن ربط مجهول الجنس والدًا أو والدة؛ حدد جنسه أولًا.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-new')),
            )
            .onSelected,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey<String>('add-other-parent-existing')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'partner and co-parent chips show states and disabled reasons, avoid duplicates, and keep the union option unified',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-chips',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('wCurrent', sex: PersonSex.female, name: 'نورة'),
          testPerson('wContracted', sex: PersonSex.female, name: 'هند'),
          testPerson('wRevocable', sex: PersonSex.female, name: 'سلمى'),
          testPerson('wIrrevocable', sex: PersonSex.female, name: 'ليلى'),
          testPerson('wWaiting', sex: PersonSex.female, name: 'منى'),
          testPerson('wWidowed', sex: PersonSex.female, name: 'هدى'),
          testPerson('wUnknown', sex: PersonSex.female, name: 'ريم'),
          testPerson('badSex', sex: PersonSex.male, name: 'خالد'),
          testPerson('badUnknown', sex: null, name: 'نور'),
          testPerson('co1', sex: PersonSex.female, name: 'أمل'),
          testPerson('co2', sex: PersonSex.female, name: 'زينب'),
          testPerson('coFoster', sex: PersonSex.female, name: 'كفالة'),
          testPerson('k1', sex: PersonSex.male, name: 'طفل'),
          testPerson('k2', sex: PersonSex.male, name: 'طفل٢'),
          testPerson('k3', sex: PersonSex.male, name: 'طفل٣'),
          testPerson('k4', sex: PersonSex.male, name: 'طفل٤'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'f', 'wCurrent'),
          testUnion('u2', 'f', 'wContracted', state: UnionState.contracted),
          testUnion(
            'u3',
            'f',
            'wRevocable',
            state: UnionState.revocablyDivorced,
          ),
          testUnion(
            'u4',
            'f',
            'wIrrevocable',
            state: UnionState.irrevocablyDivorced,
          ),
          testUnion('u5', 'f', 'wWaiting', state: UnionState.waitingPeriod),
          testUnion('u6', 'f', 'wWidowed', state: UnionState.widowed),
          testUnion('u7', 'f', 'wUnknown', state: UnionState.unknown),
          testUnion('u8', 'f', 'badSex'),
          testUnion('u9', 'f', 'badUnknown'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'k1'),
          motherLink('co1', 'k1'),
          fatherLink('f', 'k2'),
          motherLink('co2', 'k2'),
          fatherLink('f', 'k3'),
          motherLink('wCurrent', 'k3'),
          fatherLink('f', 'k4'),
          motherLink('coFoster', 'k4', type: ParentLinkType.foster),
        ],
      );
      await _openSheet(tester, tree: tree, subjectId: PersonId('f'));
      await _tapKey(tester, 'add-direct-kind-son');

      const Map<String, String> stateLabels = <String, String>{
        'wCurrent': 'قائمة (متزوجان حاليًا)',
        'wContracted': 'معقود (عقد قران فقط)',
        'wRevocable': 'طلاق رجعي (يمكن الرجوع فيه)',
        'wIrrevocable': 'طلاق بائن (لا رجعة فيه)',
        'wWaiting': 'في العدة (لم تنته بعد)',
        'wWidowed': 'ترمّل (وفاة الزوج/الزوجة)',
        'wUnknown': 'غير معروفة',
      };
      for (final MapEntry<String, String> entry in stateLabels.entries) {
        final Finder chip = find.byKey(
          ValueKey<String>('add-other-parent-partner-${entry.key}'),
        );
        expect(chip, findsOneWidget);
        expect(
          find.descendant(of: chip, matching: find.textContaining(entry.value)),
          findsOneWidget,
        );
        final ChoiceChip widget = tester.widget<ChoiceChip>(chip);
        expect(widget.onSelected, isNotNull);
      }
      // Co-parents are derived only from confirmed biological links, exclude
      // partners, and never claim a marriage.
      for (final String id in const <String>['co1', 'co2']) {
        final Finder chip = find.byKey(
          ValueKey<String>('add-other-parent-coparent-$id'),
        );
        expect(chip, findsOneWidget);
        expect(
          find.descendant(
            of: chip,
            matching: find.textContaining('أم أطفال مسجلين — بلا زيجة مسجلة'),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.byKey(
          const ValueKey<String>('add-other-parent-coparent-wCurrent'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-other-parent-coparent-coFoster'),
        ),
        findsNothing,
      );

      // Unsuitable partner chips stay visible, disabled, and explain why.
      final Finder badSexChip = find.byKey(
        const ValueKey<String>('add-other-parent-partner-badSex'),
      );
      final Finder badUnknownChip = find.byKey(
        const ValueKey<String>('add-other-parent-partner-badUnknown'),
      );
      expect(tester.widget<ChoiceChip>(badSexChip).onSelected, isNull);
      expect(tester.widget<ChoiceChip>(badUnknownChip).onSelected, isNull);
      expect(
        find.descendant(
          of: badSexChip,
          matching: find.text('الجنس غير مناسب لهذا الدور'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: badUnknownChip,
          matching: find.text('الجنس غير محدد'),
        ),
        findsOneWidget,
      );
      final Finder badSemantics = find.ancestor(
        of: badSexChip,
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              (widget.properties.label?.contains(
                    'الجنس غير مناسب لهذا الدور',
                  ) ??
                  false),
        ),
      );
      expect(badSemantics, findsOneWidget);
      expect(
        tester.widget<Semantics>(badSemantics).properties.enabled,
        isFalse,
      );

      // No duplicate keys within the section for one person/option.
      final Finder section = find.byKey(
        const ValueKey<String>('add-other-parent-section'),
      );
      expect(
        find.descendant(
          of: section,
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget.key is ValueKey<String> &&
                (widget.key! as ValueKey<String>).value.startsWith(
                  'add-other-parent-partner-',
                ),
          ),
        ),
        findsNWidgets(9),
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-coparent-co1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-coparent-co2')),
        findsOneWidget,
      );

      // Selecting a partner with an existing current union disables the union
      // option and explains the recorded state; F8's duplicate option is absent.
      await _tapKey(tester, 'add-other-parent-partner-wCurrent');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-other-parent-partner-wCurrent'),
              ),
            )
            .selected,
        isTrue,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: نورة.',
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'يوجد اتحاد حالي مسجل بالفعل بين سالم ونورة.',
      );
      final Finder unionOption = find.byKey(
        const ValueKey<String>('add-other-parent-record-union'),
      );
      expect(unionOption, findsOneWidget);
      CheckboxListTile tile = tester.widget<CheckboxListTile>(unionOption);
      expect(tile.value, isFalse);
      expect(tile.onChanged, isNull);
      expect(
        find.descendant(
          of: unionOption,
          matching: find.textContaining(
            'يوجد اتحاد حالي مسجل بالفعل: قائمة (متزوجان حاليًا).',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsNothing,
      );

      // A historical partner union allows an explicit new current union; the
      // option is off by default and drives the child-specific summary line.
      await _tapKey(tester, 'add-other-parent-partner-wContracted');
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: هند.',
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'لن يُسجَّل اتحاد حالي بين سالم والوالد الآخر.',
      );
      tile = tester.widget<CheckboxListTile>(unionOption);
      expect(tile.value, isFalse);
      expect(tile.onChanged, isNotNull);
      await _tapKey(tester, 'add-other-parent-record-union');
      expect(tester.widget<CheckboxListTile>(unionOption).value, isTrue);
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'سيُسجَّل اتحاد حالي بين سالم وهند.',
      );
      await _tapKey(tester, 'add-other-parent-record-union');
      expect(tester.widget<CheckboxListTile>(unionOption).value, isFalse);
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'لن يُسجَّل اتحاد حالي بين سالم والوالد الآخر.',
      );

      // Selecting the explicit unknown option hides the union option.
      await _tapKey(tester, 'add-other-parent-unknown');
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: غير معروف.',
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-record-union')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'partner chips follow state priority and natural union id order in LTR',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = testTree(
        id: 'f10-order-chips',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'Salem'),
          testPerson('cur2', sex: PersonSex.female, name: 'A'),
          testPerson('cur10', sex: PersonSex.female, name: 'B'),
          testPerson('con1', sex: PersonSex.female, name: 'C'),
          testPerson('rev1', sex: PersonSex.female, name: 'D'),
          testPerson('irr1', sex: PersonSex.female, name: 'E'),
          testPerson('wait1', sex: PersonSex.female, name: 'F'),
          testPerson('wid1', sex: PersonSex.female, name: 'G'),
          testPerson('unk1', sex: PersonSex.female, name: 'H'),
        ],
        unions: <UnionPeriod>[
          testUnion('u10', 'f', 'cur10'),
          testUnion('u2', 'f', 'cur2'),
          testUnion('u1', 'f', 'con1', state: UnionState.contracted),
          testUnion('u3', 'f', 'rev1', state: UnionState.revocablyDivorced),
          testUnion('u4', 'f', 'irr1', state: UnionState.irrevocablyDivorced),
          testUnion('u5', 'f', 'wait1', state: UnionState.waitingPeriod),
          testUnion('u6', 'f', 'wid1', state: UnionState.widowed),
          testUnion('u7', 'f', 'unk1', state: UnionState.unknown),
        ],
      );
      await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('f'),
        locale: const Locale('en'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      const List<(String, String)> expected = <(String, String)>[
        ('cur2', 'Current (currently married)'),
        ('cur10', 'Current (currently married)'),
        ('con1', 'Contracted (marriage contract only)'),
        ('rev1', 'Revocably divorced'),
        ('irr1', 'Irrevocably divorced'),
        ('wait1', 'Waiting period (iddah)'),
        ('wid1', 'Widowed (spouse died)'),
        ('unk1', 'Unknown'),
      ];
      final List<double> xs = <double>[];
      for (final (String id, String state) in expected) {
        final Finder chip = find.byKey(
          ValueKey<String>('add-other-parent-partner-$id'),
        );
        expect(chip, findsOneWidget);
        expect(
          find.descendant(of: chip, matching: find.textContaining(state)),
          findsOneWidget,
        );
        xs.add(tester.getTopLeft(chip).dx);
      }
      final List<double> sorted = List<double>.of(xs)..sort();
      expect(xs, orderedEquals(sorted));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new other parent form shows sex note, inner error, similar-name action, picker filter, selected card and change',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-new-flow',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('w1', sex: PersonSex.female, name: 'زوجة'),
          testPerson('c1', sex: PersonSex.female, name: 'أم مشاركة'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'هند'),
          testPerson('m3', sex: PersonSex.male, name: 'خالد'),
          testPerson('m4', sex: null, name: 'نور'),
          testPerson('k1', sex: PersonSex.male, name: 'طفل'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'f', 'w1')],
        parentLinks: <ParentLink>[
          fatherLink('f', 'k1'),
          motherLink('c1', 'k1'),
        ],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('f'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-partner-w1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-coparent-c1')),
        findsOneWidget,
      );

      await _tapKey(tester, 'add-other-parent-new');
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-new-name')),
        findsOneWidget,
      );
      expect(
        _textByKey(tester, 'add-other-parent-new-sex-note').data,
        'الجنس: أنثى — يحدده الدور',
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-error-other-parent-name-required'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-problems')),
        findsNothing,
      );
      await _enterKey(tester, 'add-relative-name-field', 'فهد');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      await _enterKey(tester, 'add-other-parent-new-name', '  نورة  ');
      expect(
        find.byKey(
          const ValueKey<String>('add-error-other-parent-name-required'),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-new-similar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-new-use-m1')),
        findsOneWidget,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: جديد — نورة.',
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'لن يُسجَّل اتحاد حالي بين سالم والوالد الآخر.',
      );

      // Using the similar existing person replaces the new-person choice with
      // the selected existing card and enables the unified union option.
      await _tapKey(tester, 'add-other-parent-new-use-m1');
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-new-name')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-new-similar')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-existing-m1')),
        findsOneWidget,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: نورة.',
      );
      final Finder unionOption = find.byKey(
        const ValueKey<String>('add-other-parent-record-union'),
      );
      expect(tester.widget<CheckboxListTile>(unionOption).value, isFalse);
      expect(tester.widget<CheckboxListTile>(unionOption).onChanged, isNotNull);
      await _tapKey(tester, 'add-other-parent-record-union');
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'سيُسجَّل اتحاد حالي بين سالم ونورة.',
      );

      // Changing the existing person opens the full-screen picker with the
      // role title, required-sex hint, and exclusions.
      await _tapKey(tester, 'add-other-parent-existing-change');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsOneWidget,
      );
      expect(
        _textByKey(tester, 'existing-person-picker-title').data,
        'اختر الأم',
      );
      expect(
        _textByKey(tester, 'existing-picker-required-sex-hint').data,
        'يعرض فقط: أنثى',
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-m1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-m2')),
        findsOneWidget,
      );
      for (final String absent in const <String>['f', 'w1', 'c1', 'm3', 'm4']) {
        expect(
          find.byKey(ValueKey<String>('existing-picker-option-$absent')),
          findsNothing,
        );
      }
      await _tapKey(tester, 'existing-picker-option-m2');
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-existing-m1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-existing-m2')),
        findsOneWidget,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: هند.',
      );
      // Changing the other parent resets the union option and summary.
      expect(tester.widget<CheckboxListTile>(unionOption).value, isFalse);
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'لن يُسجَّل اتحاد حالي بين سالم والوالد الآخر.',
      );
      await _tapKey(tester, 'add-other-parent-record-union');
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'سيُسجَّل اتحاد حالي بين سالم وهند.',
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(9));
      expect(_childParentIds(handle.latest, PersonId('p1')), <String>[
        'f:father',
        'm2:mother',
      ]);
      expect(handle.latest.unions, hasLength(2));
      final UnionPeriod createdUnion = handle.latest.unions.singleWhere(
        (UnionPeriod union) => union.id == UnionId('u2'),
      );
      expect(createdUnion.state, UnionState.current);
      expect(createdUnion.start, isNull);
      expect(createdUnion.end, isNull);
      expect(createdUnion.involves(PersonId('f')), isTrue);
      expect(createdUnion.involves(PersonId('m2')), isTrue);
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-use-m2')),
        findsOneWidget,
      );
      expect(
        _textByKey(tester, 'add-same-other-parent-title').data,
        'أم الطفل التالي: هند؟',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new other parent creates an opposite-sex person with trimmed literal name and biological link',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-new-save',
        people: <Person>[testPerson('f', sex: PersonSex.male, name: 'سالم')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('f'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      await _tapKey(tester, 'add-other-parent-new');
      expect(
        find.byKey(
          const ValueKey<String>('add-error-other-parent-name-required'),
        ),
        findsOneWidget,
      );
      await _enterKey(tester, 'add-relative-name-field', 'فهد');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      await _enterKey(tester, 'add-other-parent-new-name', '  زهرة  ');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(3));
      final Person child = handle.latest.personById(PersonId('p1'))!;
      final Person parent = handle.latest.personById(PersonId('p2'))!;
      expect(child.displayName, 'فهد');
      expect(child.sex, PersonSex.male);
      expect(parent.displayName, 'زهرة');
      expect(parent.sex, PersonSex.female);
      expect(_childParentIds(handle.latest, PersonId('p1')), <String>[
        'f:father',
        'p2:mother',
      ]);
      expect(handle.latest.unions, isEmpty);
      expect(
        _textByKey(tester, 'add-same-other-parent-title').data,
        'أم الطفل التالي: زهرة؟',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'same-parent suggestion survives typing, never auto-attributes, and hides on dismiss, use, manual choice and clean close',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-suggestion',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'هند'),
        ],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('f'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      await _enterKey(tester, 'add-relative-name-field', 'فهد');
      await _tapKey(tester, 'add-other-parent-existing');
      await _tapKey(tester, 'existing-picker-option-m1');
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-existing-m1')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.unions, isEmpty);

      final Finder suggestion = find.byKey(
        const ValueKey<String>('add-same-other-parent-suggestion'),
      );
      expect(suggestion, findsOneWidget);
      expect(
        _textByKey(tester, 'add-same-other-parent-title').data,
        'أم الطفل التالي: نورة؟',
      );
      expect(
        find.descendant(of: suggestion, matching: find.text('نعم، نفس الأم')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: suggestion, matching: find.text('ليس نفس الأم')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: suggestion,
          matching: find.text('إن لم تختر سيبقى الوالد الآخر غير معروف.'),
        ),
        findsOneWidget,
      );
      // One live region for the save banner; the suggestion card is not live.
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: suggestion,
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is Semantics && widget.properties.liveRegion == true,
          ),
        ),
        findsNothing,
      );
      final Finder banner = find.byKey(
        const ValueKey<String>('add-relative-saved'),
      );
      expect(
        find.descendant(
          of: banner,
          matching: find.textContaining('أم الطفل التالي: نورة؟'),
        ),
        findsOneWidget,
      );
      final FilledButton useButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('add-same-other-parent-use-m1')),
      );
      expect(useButton.focusNode?.hasFocus, isTrue);
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      // m1 is now a confirmed co-parent of the registered child, so she is
      // listed as a chip, not duplicated as a selected card or picker option.
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-coparent-m1')),
        findsOneWidget,
      );

      // Typing the next child's name keeps the suggestion but never selects it.
      await _enterKey(tester, 'add-relative-name-field', 'لولوة');
      expect(suggestion, findsOneWidget);
      expect(banner, findsNothing);
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 2);
      expect(_childParentIds(handle.latest, PersonId('p2')), <String>[
        'f:father',
      ]);
      expect(suggestion, findsNothing);

      // Saving a child with a known mother shows the suggestion again.
      await _enterKey(tester, 'add-relative-name-field', 'سارة');
      await _tapKey(tester, 'add-other-parent-coparent-m1');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 3);
      expect(suggestion, findsOneWidget);
      expect(_childParentIds(handle.latest, PersonId('p3')), <String>[
        'f:father',
        'm1:mother',
      ]);

      // Dismissing hides the card, keeps unknown selected and keeps the banner.
      await _tapKey(tester, 'add-same-other-parent-dismiss');
      expect(suggestion, findsNothing);
      expect(banner, findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      await _enterKey(tester, 'add-relative-name-field', 'بدر');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 4);
      expect(_childParentIds(handle.latest, PersonId('p4')), <String>[
        'f:father',
      ]);

      // A manual choice hides the suggestion immediately.
      await _enterKey(tester, 'add-relative-name-field', 'ماجد');
      await _tapKey(tester, 'add-other-parent-coparent-m1');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 5);
      expect(suggestion, findsOneWidget);
      await _tapKey(tester, 'add-other-parent-new');
      expect(suggestion, findsNothing);
      await _tapKey(tester, 'add-other-parent-unknown');
      expect(suggestion, findsNothing);
      await _enterKey(tester, 'add-relative-name-field', 'زيد');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 6);
      expect(_childParentIds(handle.latest, PersonId('p6')), <String>[
        'f:father',
      ]);

      // Explicit use selects the suggested co-parent, focuses the child name,
      // and the next save links her without inventing a union.
      await _enterKey(tester, 'add-relative-name-field', 'علي');
      await _tapKey(tester, 'add-other-parent-coparent-m1');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 7);
      expect(suggestion, findsOneWidget);
      await _enterKey(tester, 'add-relative-name-field', 'يوسف');
      await _tapKey(tester, 'add-same-other-parent-use-m1');
      expect(suggestion, findsNothing);
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-other-parent-coparent-m1'),
              ),
            )
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isFalse,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: نورة.',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-relative-name-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 8);
      expect(_childParentIds(handle.latest, PersonId('p8')), <String>[
        'f:father',
        'm1:mother',
      ]);
      expect(handle.latest.unions, isEmpty);

      // Verify no child was attributed to any unselected mother.
      for (final String id in const <String>['p1', 'p3', 'p5', 'p7', 'p8']) {
        expect(_childParentIds(handle.latest, PersonId(id)), <String>[
          'f:father',
          'm1:mother',
        ]);
      }
      for (final String id in const <String>['p2', 'p4', 'p6']) {
        expect(_childParentIds(handle.latest, PersonId(id)), <String>[
          'f:father',
        ]);
      }
      for (final Person person in handle.latest.people) {
        expect(
          handle.latest
              .parentLinksOfParent(person.id)
              .where((ParentLink link) => link.parentId == PersonId('m2')),
          isEmpty,
        );
      }

      // Clean close after a save with a visible suggestion closes at once.
      expect(suggestion, findsOneWidget);
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-person-discard-dialog')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(handle.changes, 8);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'spouse shortcuts require opposite known sex, set a visible other parent, focus the child name, and create no extra union',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-shortcut',
        people: <Person>[testPerson('f', sex: PersonSex.female, name: 'مريم')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('f'),
      );
      await _selectOtherKind(tester, AddRelativeKind.husband);
      await _enterKey(tester, 'add-relative-name-field', 'أحمد');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(2));
      // The spouse save itself records the single current union; shortcuts and
      // the following child save must never add another one.
      expect(handle.latest.unions, hasLength(1));
      expect(handle.latest.unions.single.isCurrent, isTrue);
      expect(handle.latest.unions.single.involves(PersonId('f')), isTrue);
      expect(handle.latest.unions.single.involves(PersonId('p1')), isTrue);
      final Finder sonShortcut = find.byKey(
        const ValueKey<String>('add-spouse-shortcut-son-p1'),
      );
      final Finder daughterShortcut = find.byKey(
        const ValueKey<String>('add-spouse-shortcut-daughter-p1'),
      );
      expect(sonShortcut, findsOneWidget);
      expect(daughterShortcut, findsOneWidget);
      expect(
        find.descendant(of: sonShortcut, matching: find.text('ابن من أحمد')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: daughterShortcut,
          matching: find.text('ابنة من أحمد'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(sonShortcut).focusNode?.hasFocus,
        isTrue,
      );
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsNothing,
      );

      await _tapKey(tester, 'add-spouse-shortcut-son-p1');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-direct-kind-son')),
            )
            .selected,
        isTrue,
      );
      expect(_textByKey(tester, 'add-other-parent-title').data, 'الأب');
      // The saved husband is a registered partner, so his chip is the visible
      // selected source and the union option reflects the existing union.
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-partner-p1')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-partner-p1')),
            )
            .selected,
        isTrue,
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-existing-p1')),
        findsNothing,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-parent'),
        'الوالد الآخر: أحمد.',
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'يوجد اتحاد حالي مسجل بالفعل بين مريم وأحمد.',
      );
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(
                const ValueKey<String>('add-other-parent-record-union'),
              ),
            )
            .onChanged,
        isNull,
      );
      expect(sonShortcut, findsNothing);
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsNothing,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-relative-name-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      expect(handle.latest.people, hasLength(2));

      await _enterKey(tester, 'add-relative-name-field', 'سامي');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 2);
      expect(_childParentIds(handle.latest, PersonId('p2')), <String>[
        'f:mother',
        'p1:father',
      ]);
      expect(handle.latest.unions, hasLength(1));
      expect(handle.latest.unions.single.id, UnionId('u1'));
      expect(tester.takeException(), isNull);
      expect(
        _textByKey(tester, 'add-same-other-parent-title').data,
        'أب الطفل التالي: أحمد؟',
      );
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('add-same-other-parent-use-p1'),
          ),
          matching: find.text('نعم، نفس الأب'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('add-same-other-parent-dismiss'),
          ),
          matching: find.text('ليس نفس الأب'),
        ),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-person-discard-dialog')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'spouse shortcuts stay hidden for same-sex, unknown-sex center and vanish on the first manual edit',
    (WidgetTester tester) async {
      // Same-sex wife save succeeds but offers no child shortcut.
      final FamilyTree sameSex = testTree(
        id: 'f10-shortcut-same',
        people: <Person>[testPerson('f', sex: PersonSex.female, name: 'مريم')],
      );
      await _openSheet(tester, tree: sameSex, subjectId: PersonId('f'));
      await _selectOtherKind(tester, AddRelativeKind.wife);
      await _enterKey(tester, 'add-relative-name-field', 'نورة');
      await _tapKey(tester, 'add-relative-save');
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(find.textContaining('ابن من'), findsNothing);
      expect(find.textContaining('ابنة من'), findsNothing);
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );

      // Unknown-sex center still saves a spouse normally without shortcuts.
      final FamilyTree unknownCenter = testTree(
        id: 'f10-shortcut-unknown',
        people: <Person>[testPerson('u', sex: null, name: 'نور')],
      );
      await _openSheet(tester, tree: unknownCenter, subjectId: PersonId('u'));
      await _selectOtherKind(tester, AddRelativeKind.husband);
      await _enterKey(tester, 'add-relative-name-field', 'سامي');
      await _tapKey(tester, 'add-relative-save');
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(find.textContaining('ابن من'), findsNothing);
      expect(find.textContaining('ابنة من'), findsNothing);
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );

      // A valid opposite-sex spouse save shows shortcuts, then the first
      // manual edit to the draft hides them.
      final FamilyTree opposite = testTree(
        id: 'f10-shortcut-edit',
        people: <Person>[
          testPerson('f', sex: PersonSex.female, name: 'مريم'),
          testPerson('h', sex: PersonSex.male, name: 'أحمد'),
        ],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: opposite,
        subjectId: PersonId('f'),
      );
      await _selectOtherKind(tester, AddRelativeKind.husband);
      await _tapKey(tester, 'add-target-existing');
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _tapKey(tester, 'existing-picker-option-h');
      expect(
        find.byKey(const ValueKey<String>('add-existing-selected')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(2));
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-son-h')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-daughter-h')),
        findsOneWidget,
      );
      await _enterKey(tester, 'add-relative-name-field', 'س');
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-son-h')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-daughter-h')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'non-child parent rows keep the F8 union option while child and spouse flows never show a contradictory union summary',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-f8-union',
        people: <Person>[testPerson('f', sex: PersonSex.male, name: 'سالم')],
      );
      await _openSheet(tester, tree: tree, subjectId: PersonId('f'));
      await _tapKey(tester, 'add-direct-kind-brother');
      await _enterKey(tester, 'add-relative-name-field', 'خالد');
      await _tapKey(tester, 'add-person-relatives-toggle');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-father');
      await _enterKey(tester, 'add-person-row-name-1', 'أب');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-mother');
      await _enterKey(tester, 'add-person-row-name-2', 'أم');
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsOneWidget,
      );
      expect(
        _textByKey(tester, 'add-person-summary-union').data,
        'لن يُسجَّل اتحاد بين الوالدين.',
      );
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-section')),
        findsNothing,
      );
      await _tapKey(tester, 'add-person-link-parents-spouse');
      expect(
        _textByKey(tester, 'add-person-summary-union').data,
        'سيُسجَّل اتحاد حالي بين الوالدين.',
      );
      await _closeSheet(tester);

      // Child relation replaces the F8 line with the child-specific summary
      // and never shows the generic "no union between parents" line.
      await _openSheet(tester, tree: tree, subjectId: PersonId('f'));
      await _tapKey(tester, 'add-direct-kind-son');
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsNothing,
      );
      expect(
        _summaryLine(tester, 'add-relative-summary-other-union'),
        'لن يُسجَّل اتحاد حالي بين سالم والوالد الآخر.',
      );
      expect(find.text('لن يُسجَّل اتحاد بين الوالدين.'), findsNothing);
      await _closeSheet(tester);

      // Spouse relation shows no contradictory parents-union line either.
      await _openSheet(tester, tree: tree, subjectId: PersonId('f'));
      await _selectOtherKind(tester, AddRelativeKind.wife);
      expect(
        find.byKey(const ValueKey<String>('add-other-parent-section')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsNothing,
      );
      expect(find.text('لن يُسجَّل اتحاد بين الوالدين.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'F10 sheet fits 320x640 at 200 percent in both languages, themes and RTL/LTR with keyboard inset',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree tree = testTree(
        id: 'f10-a11y',
        people: <Person>[
          testPerson(
            'f',
            sex: PersonSex.male,
            name: 'عبد الرحمن بن محمد الطويل',
          ),
          testPerson(
            'w1',
            sex: PersonSex.female,
            name: 'نورة بنت عبد الله Mixed 123',
          ),
          testPerson('w2', sex: PersonSex.female, name: 'هند بنت سالم'),
          testPerson('bad', sex: PersonSex.male, name: 'خالد'),
          testPerson(
            'c1',
            sex: PersonSex.female,
            name: 'أم الأطفال المشاركة الطويلة',
          ),
          testPerson('k1', sex: PersonSex.male, name: 'طفل موجود'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'f', 'w1'),
          testUnion('u2', 'f', 'w2', state: UnionState.contracted),
          testUnion('u3', 'f', 'bad'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'k1'),
          motherLink('c1', 'k1'),
        ],
      );

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in const <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          final _HostHandle handle = await _openSheet(
            tester,
            tree: tree,
            subjectId: PersonId('f'),
            locale: locale,
            themeMode: mode,
            viewInsetsBottom: 180,
          );
          final AppLocalizations l10n = AppLocalizations.of(
            tester.element(
              find.byKey(const ValueKey<String>('add-relative-sheet')),
            ),
          );
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'add-direct-kind-son');
          expect(tester.takeException(), isNull);
          expect(
            _textByKey(tester, 'add-other-parent-title').data,
            l10n.addRowKindMother,
          );
          final Finder section = find.byKey(
            const ValueKey<String>('add-other-parent-section'),
          );
          expect(section, findsOneWidget);
          expect(
            find.descendant(of: section, matching: find.byType(Wrap)),
            findsOneWidget,
          );
          final Finder partnerChip = find.byKey(
            const ValueKey<String>('add-other-parent-partner-w1'),
          );
          final Finder coparentChip = find.byKey(
            const ValueKey<String>('add-other-parent-coparent-c1'),
          );
          expect(partnerChip, findsOneWidget);
          expect(coparentChip, findsOneWidget);
          expect(tester.getSize(partnerChip).height, greaterThanOrEqualTo(48));
          expect(tester.getSize(coparentChip).height, greaterThanOrEqualTo(48));
          final String partnerLabel = l10n.addOtherParentPartnerOption(
            'نورة بنت عبد الله Mixed 123',
            l10n.unionStateCurrent,
          );
          final Finder enabledSemantics = find.descendant(
            of: section,
            matching: find.byWidgetPredicate(
              (Widget widget) =>
                  widget is Semantics &&
                  widget.properties.button == true &&
                  widget.properties.label == partnerLabel,
            ),
          );
          expect(enabledSemantics, findsOneWidget);
          expect(
            tester.widget<Semantics>(enabledSemantics).properties.enabled,
            isTrue,
          );
          final Finder disabledSemantics = find.descendant(
            of: section,
            matching: find.byWidgetPredicate(
              (Widget widget) =>
                  widget is Semantics &&
                  widget.properties.button == true &&
                  (widget.properties.label?.contains('خالد') ?? false),
            ),
          );
          expect(disabledSemantics, findsOneWidget);
          expect(
            tester.widget<Semantics>(disabledSemantics).properties.enabled,
            isFalse,
          );
          expect(
            tester.widget<Semantics>(disabledSemantics).properties.label,
            contains(l10n.addOtherParentDisabledSexUnsuitable),
          );
          final Finder existingButton = find.byKey(
            const ValueKey<String>('add-other-parent-existing'),
          );
          await tester.ensureVisible(existingButton);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(existingButton).height,
            greaterThanOrEqualTo(48),
          );

          // Select a partner whose current union already exists: the option is
          // disabled with its state note. A historical partner then allows the
          // explicit toggle. Long titles still render inside the narrow sheet.
          await _tapKey(tester, 'add-other-parent-partner-w1');
          expect(
            tester.widget<Semantics>(enabledSemantics).properties.selected,
            isTrue,
          );
          final Finder unionTile = find.byKey(
            const ValueKey<String>('add-other-parent-record-union'),
          );
          expect(unionTile, findsOneWidget);
          CheckboxListTile unionWidget = tester.widget<CheckboxListTile>(
            unionTile,
          );
          expect(unionWidget.value, isFalse);
          expect(unionWidget.onChanged, isNull);
          await _tapKey(tester, 'add-other-parent-partner-w2');
          await tester.ensureVisible(unionTile);
          await tester.pumpAndSettle();
          unionWidget = tester.widget<CheckboxListTile>(unionTile);
          expect(unionWidget.value, isFalse);
          expect(unionWidget.onChanged, isNotNull);
          final Rect unionRect = tester.getRect(unionTile);
          await tester.tapAt(Offset(unionRect.center.dx, unionRect.top + 24));
          await tester.pumpAndSettle();
          expect(tester.widget<CheckboxListTile>(unionTile).value, isTrue);
          expect(tester.takeException(), isNull);

          // Switching to a new other parent resets and hides the union option
          // until a valid name exists, and exposes the inner name error.
          await _tapKey(tester, 'add-other-parent-new');
          expect(
            find.byKey(
              const ValueKey<String>('add-error-other-parent-name-required'),
            ),
            findsOneWidget,
          );
          expect(unionTile, findsNothing);
          await _enterKey(
            tester,
            'add-other-parent-new-name',
            'أم طويلة الاسم Mixed Latin 123',
          );
          expect(
            find.byKey(
              const ValueKey<String>('add-error-other-parent-name-required'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('add-other-parent-new-sex-note')),
            findsOneWidget,
          );
          expect(unionTile, findsOneWidget);
          expect(tester.widget<CheckboxListTile>(unionTile).value, isFalse);
          await _enterKey(
            tester,
            'add-relative-name-field',
            'اسم طويل جدًا لاختبار الالتفاف والإتاحة 123',
          );
          expect(tester.takeException(), isNull);

          // Three relative rows on a child relation: parent kinds are hidden.
          await _tapKey(tester, 'add-person-relatives-toggle');
          await _tapKey(tester, 'add-person-add-relative');
          expect(
            find.byKey(const ValueKey<String>('add-row-kind-father')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('add-row-kind-mother')),
            findsNothing,
          );
          await _tapKey(tester, 'add-row-kind-brother');
          await _enterKey(
            tester,
            'add-person-row-name-1',
            'أخ باسم طويل جدًا للاختبار',
          );
          await _tapKey(tester, 'add-person-add-relative');
          await _tapKey(tester, 'add-row-kind-sister');
          await _enterKey(
            tester,
            'add-person-row-name-2',
            'أخت باسم طويل جدًا للاختبار',
          );
          await _tapKey(tester, 'add-person-add-relative');
          await _tapKey(tester, 'add-row-kind-son');
          await _enterKey(
            tester,
            'add-person-row-name-3',
            'ابن باسم طويل جدًا للاختبار',
          );
          expect(tester.takeException(), isNull);
          for (final String key in const <String>[
            'add-person-row-delete-1',
            'add-person-row-delete-2',
            'add-person-row-delete-3',
          ]) {
            final Size deleteSize = tester.getSize(find.byKey(ValueKey(key)));
            expect(deleteSize.width, greaterThanOrEqualTo(48));
            expect(deleteSize.height, greaterThanOrEqualTo(48));
          }

          // Save remains reachable above the simulated keyboard.
          final Finder saveButton = find.byKey(
            const ValueKey<String>('add-relative-save'),
          );
          await tester.ensureVisible(saveButton);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(saveButton).bottom,
            lessThanOrEqualTo(640 - 180 + 1),
          );
          await _tapKey(tester, 'add-relative-save');
          expect(handle.changes, 1);
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('add-relative-saved')),
            findsOneWidget,
          );
          final Finder suggestion = find.byKey(
            const ValueKey<String>('add-same-other-parent-suggestion'),
          );
          expect(suggestion, findsOneWidget);
          expect(
            _textByKey(tester, 'add-same-other-parent-title').data,
            l10n.addSameOtherParentTitle(
              l10n.addSameOtherParentRoleMother,
              'أم طويلة الاسم Mixed Latin 123',
            ),
          );
          // Single live region for the combined save announcement, and the
          // suggestion action buttons keep 48dp targets and receive focus.
          expect(
            find.byWidgetPredicate(
              (Widget widget) =>
                  widget is Semantics && widget.properties.liveRegion == true,
            ),
            findsOneWidget,
          );
          final Finder useSuggestion = find.byKey(
            const ValueKey<String>('add-same-other-parent-use-p2'),
          );
          final Finder dismissSuggestion = find.byKey(
            const ValueKey<String>('add-same-other-parent-dismiss'),
          );
          expect(useSuggestion, findsOneWidget);
          expect(dismissSuggestion, findsOneWidget);
          expect(
            tester.getSize(useSuggestion).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getSize(dismissSuggestion).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.widget<FilledButton>(useSuggestion).focusNode?.hasFocus,
            isTrue,
          );
          // Clean close with the suggestion visible needs no discard dialog.
          await _tapKey(tester, 'add-relative-close');
          expect(
            find.byKey(const ValueKey<String>('add-person-discard-dialog')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('add-relative-sheet')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
