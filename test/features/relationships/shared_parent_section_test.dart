import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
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

Future<void> _pickExisting(
  WidgetTester tester, {
  required String search,
  required String optionKey,
  String? closeInstead,
}) async {
  await _tapKey(tester, 'existing-picker-search');
  await tester.enterText(
    find.byKey(const ValueKey<String>('existing-picker-search')),
    search,
  );
  await tester.pumpAndSettle();
  if (closeInstead != null) {
    await _tapKey(tester, closeInstead);
  } else {
    await _tapKey(tester, optionKey);
  }
}

Finder _semanticsWithLabelContaining(String text) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is Semantics && (widget.properties.label ?? '').contains(text),
);

int _liveRegionCount(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .where((Semantics semantics) => semantics.properties.liveRegion == true)
    .length;

FamilyTree _candidateTree({String id = 'f13-ui'}) => testTree(
  id: id,
  people: <Person>[
    testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
    testPerson('p2', sex: PersonSex.female, name: 'نورة'),
    testPerson('p3', sex: PersonSex.male, name: 'خالد'),
    testPerson('p4', sex: PersonSex.female, name: 'سلمى'),
    testPerson('p5', sex: PersonSex.male, name: 'عمر'),
  ],
);

void main() {
  testWidgets(
    'shared section visibility, ordering, existing-target rule, and hidden parent rows/no union',
    (WidgetTester tester) async {
      final FamilyTree tree = _candidateTree();
      await _openSheet(tester, tree: tree, subjectId: PersonId('p1'));

      await _tapKey(tester, 'add-direct-kind-brother');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-card')),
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
      // Required order for the new-target sibling flow.
      final double relationY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-direct-kind-brother')),
          )
          .dy;
      final double targetModeY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('add-target-new')))
          .dy;
      final double newFieldsY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-relative-name-field')),
          )
          .dy;
      final double sharedY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-shared-parent-section')),
          )
          .dy;
      final double relativesY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-person-relatives-section')),
          )
          .dy;
      final double summaryY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-relative-summary')),
          )
          .dy;
      expect(relationY, lessThan(targetModeY));
      expect(targetModeY, lessThan(newFieldsY));
      expect(newFieldsY, lessThan(sharedY));
      expect(sharedY, lessThan(relativesY));
      expect(relativesY, lessThan(summaryY));

      // Sibling parent rows are hidden from the relatives picker.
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
      expect(
        find.byKey(const ValueKey<String>('add-row-kind-brother')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-row-kind-brother');

      // Unspecified sibling never shows the section.
      await _selectOtherKind(tester, AddRelativeKind.siblingUnspecified);
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsNothing,
      );

      // Non-sibling relationship never shows the section.
      await _tapKey(tester, 'add-direct-kind-son');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsNothing,
      );

      // Existing target: hidden before target choice, visible after choosing it.
      await _tapKey(tester, 'add-direct-kind-sister');
      await _tapKey(tester, 'add-target-existing');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsNothing,
      );
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _pickExisting(
        tester,
        search: 'p2',
        optionKey: 'existing-picker-option-p2',
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsOneWidget,
      );
      final double existingY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-existing-selected')),
          )
          .dy;
      final double sharedExistingY = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('add-shared-parent-section')),
          )
          .dy;
      expect(existingY, lessThan(sharedExistingY));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pinned parents are read-only with summary, save success, one liveRegion, and reset',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'pinned-ui',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('m', sex: PersonSex.female, name: 'الأم'),
          testPerson('mom', sex: PersonSex.female, name: 'أمي'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'mom'),
          motherLink('m', 'mom'),
        ],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('mom'),
      );
      await _tapKey(tester, 'add-direct-kind-sister');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-pinned')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-pinned')),
        findsOneWidget,
      );
      for (final String role in <String>['father', 'mother']) {
        expect(
          find.byKey(ValueKey<String>('add-shared-parent-$role-existing')),
          findsNothing,
        );
        expect(
          find.byKey(ValueKey<String>('add-shared-parent-$role-new')),
          findsNothing,
        );
        expect(
          find.byKey(ValueKey<String>('add-shared-parent-$role-unknown')),
          findsNothing,
        );
        expect(
          find.byKey(ValueKey<String>('add-shared-parent-$role-change')),
          findsNothing,
        );
      }
      expect(
        _semanticsWithLabelContaining('الأب المثبت: الأب'),
        findsOneWidget,
      );
      expect(
        _semanticsWithLabelContaining('الأم المثبت: الأم'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-summary-father')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-summary-mother')),
        findsOneWidget,
      );
      final String fatherSummary = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('add-shared-parent-summary-father'),
            ),
          )
          .data!;
      expect(fatherSummary, contains('الأب'));
      expect(fatherSummary, contains('\u2066الأب\u2069'));

      await _enterKey(tester, 'add-relative-name-field', 'خالة');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNotNull,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      final FamilyTree saved = handle.latest;
      expect(saved.people, hasLength(4));
      expect(saved.people.last.displayName, 'خالة');
      expect(saved.claims, isEmpty);
      expect(saved.unions, isEmpty);
      final PersonId sisterId = saved.people.last.id;
      expect(
        saved
            .parentLinksOfChild(sisterId)
            .map((ParentLink link) => link.parentId)
            .toSet(),
        <PersonId>{PersonId('f'), PersonId('m')},
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-saved-guidance')),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-saved-under-review'),
        ),
        findsNothing,
      );
      expect(_liveRegionCount(tester), 1);
      // Successful save resets the draft but keeps relation and pinned roles.
      expect(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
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
      expect(
        _semanticsWithLabelContaining('الأب المثبت: الأب'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'picker filters by role sex and excludes center/other slot, focus moves, summary and saved guidance',
    (WidgetTester tester) async {
      final FamilyTree tree = _candidateTree();
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-sister');
      await _enterKey(tester, 'add-relative-name-field', 'خالة');

      await _tapKey(tester, 'add-shared-parent-father-existing');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('existing-person-picker-title'),
              ),
            )
            .data,
        'اختر الأب',
      );
      // Male-only list, center excluded.
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p5')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p2')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p4')),
        findsNothing,
      );
      await _tapKey(tester, 'existing-picker-option-p3');
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-father-existing-p3'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-change'),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      // Change opens the picker again; cancel returns focus to change button.
      await _tapKey(tester, 'add-shared-parent-father-change');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsOneWidget,
      );
      await _tapKey(tester, 'existing-picker-close');
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-change'),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      // Cancelling from the existing option itself focuses that option.
      await _tapKey(tester, 'add-shared-parent-father-existing');
      await _tapKey(tester, 'existing-picker-close');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-existing'),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      // Selecting new moves focus to the role name field and shows fixed sex.
      await _tapKey(tester, 'add-shared-parent-mother-new');
      final TextField motherNameField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-new-name')),
      );
      expect(motherNameField.focusNode?.hasFocus, isTrue);
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-mother-new-sex'),
              ),
            )
            .data,
        contains('أنثى'),
      );
      await _enterKey(
        tester,
        'add-shared-parent-mother-new-name',
        '  أم نور  ',
      );

      // Existing selected for father, then switch to unknown for guidance.
      await _tapKey(tester, 'add-shared-parent-father-unknown');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-guidance')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-guidance'),
              ),
            )
            .data,
        contains('أحمد'),
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-unknown'),
              ),
            )
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-existing'),
              ),
            )
            .selected,
        isFalse,
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-father-existing-p3'),
        ),
        findsNothing,
      );

      final String summaryFather = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('add-shared-parent-summary-father'),
            ),
          )
          .data!;
      expect(summaryFather, contains('غير معروف'));
      final String summaryMother = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('add-shared-parent-summary-mother'),
            ),
          )
          .data!;
      expect(summaryMother, contains('جديد'));
      expect(summaryMother, contains('\u2066أم نور\u2069'));

      // Other-slot exclusion: mother existing picker hides already chosen father.
      await _tapKey(tester, 'add-shared-parent-father-existing');
      await _pickExisting(
        tester,
        search: 'p3',
        optionKey: 'existing-picker-option-p3',
      );
      await _tapKey(tester, 'add-shared-parent-mother-existing');
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p3')),
        findsNothing,
      );
      await _tapKey(tester, 'existing-picker-close');
      // Switch mother back to new and enter trimmed name.
      await _tapKey(tester, 'add-shared-parent-mother-new');
      await _enterKey(
        tester,
        'add-shared-parent-mother-new-name',
        '  أم نور  ',
      );
      // Father stays existing p3; change to unknown for guidance save.
      await _tapKey(tester, 'add-shared-parent-father-unknown');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNotNull,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      final FamilyTree saved = handle.latest;
      final Person mother = saved.people.firstWhere(
        (Person person) => person.displayName == 'أم نور',
      );
      expect(mother.sex, PersonSex.female);
      expect(saved.unions, isEmpty);
      expect(saved.claims, hasLength(2));
      expect(
        saved.claims.map((RelationClaim claim) => claim.relation).toSet(),
        <ClaimRelation>{ClaimRelation.fullSister, ClaimRelation.fullBrother},
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-saved-guidance')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-saved-under-review'),
        ),
        findsNothing,
      );
      expect(_liveRegionCount(tester), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'missing roles, footer hint, inner error, stale rejection keeps draft, and failure liveRegion/focus',
    (WidgetTester tester) async {
      final FamilyTree tree = _candidateTree();
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-sister');
      await _enterKey(tester, 'add-relative-name-field', 'خالة');
      await _tapKey(tester, 'add-target-existing');
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _pickExisting(
        tester,
        search: 'p2',
        optionKey: 'existing-picker-option-p2',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      final String hint = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('add-person-footer-hint')),
          )
          .data!;
      expect(hint, contains('اختر الأب'));
      expect(hint, contains('اختر الأم'));
      // No red role error before interaction for unset roles.
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-error')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-error')),
        findsNothing,
      );

      // Choosing new with blank name shows the inner role error immediately.
      await _tapKey(tester, 'add-shared-parent-father-new');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-error')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-error'),
              ),
            )
            .data,
        contains('أدخل اسم الوالد المشترك'),
      );
      await _enterKey(tester, 'add-shared-parent-father-new-name', 'خالد');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-error')),
        findsNothing,
      );
      await _tapKey(tester, 'add-shared-parent-mother-existing');
      // The picker filters by the mother role sex: only female people appear.
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p3')),
        findsNothing,
      );
      await _pickExisting(
        tester,
        search: 'p4',
        optionKey: 'existing-picker-option-p4',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNotNull,
      );

      // Simulate the chosen mother disappearing from latestTree.
      handle.latest = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((Person person) => person.id != PersonId('p4'))
            .toList(),
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 0);
      expect(
        find.byKey(const ValueKey<String>('add-relative-problems')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-error')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-mother-error'),
              ),
            )
            .data,
        contains('لم يعد موجودًا'),
      );
      expect(_liveRegionCount(tester), 1);
      // Draft/choices are retained after rejection.
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-mother-existing-p4'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-new-name'),
              ),
            )
            .controller!
            .text,
        'خالد',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reset matrix, within-role clearing, dirty close dialog, and clean save reset',
    (WidgetTester tester) async {
      final FamilyTree tree = _candidateTree();
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-sister');
      await _enterKey(tester, 'add-relative-name-field', 'خالة');
      await _tapKey(tester, 'add-shared-parent-father-new');
      await _enterKey(tester, 'add-shared-parent-father-new-name', 'أب');
      await _tapKey(tester, 'add-shared-parent-mother-unknown');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-new-name')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-guidance')),
        findsOneWidget,
      );

      // Relation change resets everything.
      await _tapKey(tester, 'add-direct-kind-brother');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-new-name')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-guidance')),
        findsNothing,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-unknown'),
              ),
            )
            .selected,
        isFalse,
      );

      // Within-role switch clears the unused field.
      await _tapKey(tester, 'add-shared-parent-father-new');
      await _enterKey(tester, 'add-shared-parent-father-new-name', 'أب');
      await _tapKey(tester, 'add-shared-parent-father-unknown');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-new-name')),
        findsNothing,
      );
      await _tapKey(tester, 'add-shared-parent-father-new');
      expect(
        tester
            .widget<TextField>(
              find.byKey(
                const ValueKey<String>('add-shared-parent-father-new-name'),
              ),
            )
            .controller!
            .text,
        isEmpty,
      );
      await _tapKey(tester, 'add-shared-parent-father-existing');
      await _pickExisting(
        tester,
        search: 'p3',
        optionKey: 'existing-picker-option-p3',
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-father-existing-p3'),
        ),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-shared-parent-father-new');
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-father-existing-p3'),
        ),
        findsNothing,
      );

      // Target mode change resets the section; existing target change also resets.
      await _tapKey(tester, 'add-shared-parent-mother-unknown');
      await _tapKey(tester, 'add-target-existing');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-section')),
        findsNothing,
      );
      await _tapKey(tester, 'add-target-new');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-guidance')),
        findsNothing,
      );
      await _tapKey(tester, 'add-target-existing');
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _pickExisting(
        tester,
        search: 'p2',
        optionKey: 'existing-picker-option-p2',
      );
      await _tapKey(tester, 'add-shared-parent-father-unknown');
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-guidance')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _pickExisting(
        tester,
        search: 'p3',
        optionKey: 'existing-picker-option-p3',
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-guidance')),
        findsNothing,
      );

      // Dirty close with only a section change asks; keep editing preserves.
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-person-discard-dialog')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-person-keep-editing');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-relative-close');
      await _tapKey(tester, 'add-person-discard');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(handle.changes, 0);

      // Fresh sheet: success resets section choices and keeps relation.
      final _HostHandle fresh = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-sister');
      await _enterKey(tester, 'add-relative-name-field', 'خالة');
      await _tapKey(tester, 'add-shared-parent-father-unknown');
      await _tapKey(tester, 'add-shared-parent-mother-unknown');
      await _tapKey(tester, 'add-relative-save');
      expect(fresh.changes, 1);
      expect(fresh.latest.claims, hasLength(2));
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-guidance')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-guidance')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-saved-guidance')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching from another relation keeps a prior parent row with removable error; union option stays hidden',
    (WidgetTester tester) async {
      final FamilyTree tree = _candidateTree();
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-father');
      await _enterKey(tester, 'add-relative-name-field', 'الأب الجديد');
      await _tapKey(tester, 'add-person-relatives-toggle');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-father');
      await _enterKey(tester, 'add-person-row-name-1', 'جد');
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsOneWidget,
      );

      await _tapKey(tester, 'add-direct-kind-brother');
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-row-error-1')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-person-row-error-1')),
            )
            .data,
        contains('صفوف الأب والأم لا تُستخدم لصلة الأخوة'),
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsNothing,
      );
      await _tapKey(tester, 'add-shared-parent-father-new');
      await _enterKey(tester, 'add-shared-parent-father-new-name', 'أب');
      await _tapKey(tester, 'add-shared-parent-mother-unknown');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );

      // Remove the conflicting row: error disappears and sibling picker hides parents.
      await _tapKey(tester, 'add-person-row-delete-1');
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-row-error-1')),
        findsNothing,
      );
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
      await _enterKey(tester, 'add-person-row-name-2', 'أخ');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNotNull,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.unions, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'saved underReview warning appears inside the single liveRegion',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'under-review-ui',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'p1'), fatherLink('f', 'p2')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      // maternalBrother with a shared confirmed father contradicts the claim.
      await _selectOtherKind(tester, AddRelativeKind.maternalBrother);
      await _tapKey(tester, 'add-target-existing');
      await _tapKey(tester, 'add-relative-existing-search-field');
      await _pickExisting(
        tester,
        search: 'p2',
        optionKey: 'existing-picker-option-p2',
      );
      // Maternal kind requires only the mother; choose it explicitly unknown.
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-mother-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-father-card')),
        findsNothing,
      );
      await _tapKey(tester, 'add-shared-parent-mother-unknown');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(
        handle.latest.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.underReview,
        ),
        isTrue,
      );
      expect(
        find.byKey(const ValueKey<String>('add-shared-parent-saved-guidance')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('add-shared-parent-saved-under-review'),
        ),
        findsOneWidget,
      );
      expect(_liveRegionCount(tester), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'F13 shared section fits 320x640 at 200 percent in Arabic/English, light/dark, both directions, keyboard inset and 48dp targets',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree tree = testTree(
        id: 'shared-a11y',
        people: <Person>[
          testPerson(
            'p1',
            sex: PersonSex.male,
            name: 'عبد الرحمن بن محمد الطويل',
          ),
        ],
      );
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in const <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await _openSheet(
            tester,
            tree: tree,
            subjectId: PersonId('p1'),
            locale: locale,
            themeMode: mode,
            viewInsetsBottom: 180,
          );
          await _tapKey(tester, 'add-direct-kind-sister');
          await _enterKey(
            tester,
            'add-relative-name-field',
            'خالة طويلة الاسم Mixed Latin 123',
          );
          expect(
            find.byKey(const ValueKey<String>('add-shared-parent-section')),
            findsOneWidget,
          );
          // Every role option and field has a 48dp target and wraps.
          expect(find.byType(Wrap), findsWidgets);
          for (final String role in <String>['father', 'mother']) {
            for (final String option in <String>[
              'existing',
              'new',
              'unknown',
            ]) {
              final Finder finder = find.byKey(
                ValueKey<String>('add-shared-parent-$role-$option'),
              );
              await tester.ensureVisible(finder);
              await tester.pumpAndSettle();
              expect(
                tester.getSize(finder).height,
                greaterThanOrEqualTo(48),
                reason: '$role $option',
              );
            }
          }
          final String roleLabel = locale.languageCode == 'ar'
              ? 'الأب'
              : 'Father';
          expect(_semanticsWithLabelContaining(roleLabel), findsWidgets);

          await _tapKey(tester, 'add-shared-parent-father-new');
          final TextField fatherField = tester.widget<TextField>(
            find.byKey(
              const ValueKey<String>('add-shared-parent-father-new-name'),
            ),
          );
          expect(fatherField.focusNode?.hasFocus, isTrue);
          expect(
            tester
                .getSize(
                  find.byKey(
                    const ValueKey<String>('add-shared-parent-father-new-name'),
                  ),
                )
                .height,
            greaterThanOrEqualTo(48),
          );
          await _enterKey(
            tester,
            'add-shared-parent-father-new-name',
            'أب Mixed 123',
          );
          await _tapKey(tester, 'add-shared-parent-mother-unknown');
          expect(
            find.byKey(
              const ValueKey<String>('add-shared-parent-mother-guidance'),
            ),
            findsOneWidget,
          );
          final String summary = tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('add-shared-parent-summary-father'),
                ),
              )
              .data!;
          expect(summary, contains('\u2066أب Mixed 123\u2069'));
          final Finder save = find.byKey(
            const ValueKey<String>('add-relative-save'),
          );
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          expect(tester.getSize(save).height, greaterThanOrEqualTo(48));
          expect(tester.getRect(save).bottom, lessThanOrEqualTo(640 - 180 + 2));
          expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'add-relative-close');
          await _tapKey(tester, 'add-person-discard');
        }
      }
    },
  );
}
