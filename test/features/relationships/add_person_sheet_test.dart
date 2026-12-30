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

void main() {
  testWidgets(
    'first person sheet disables save until sex, saves unknown as null, and closes',
    (WidgetTester tester) async {
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'عائلة الاختبار',
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: empty,
        subjectId: null,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-subject')),
        findsNothing,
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
        find.byKey(const ValueKey<String>('add-person-footer-hint')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-sex-locked-note')),
        findsNothing,
      );
      // No autofocus on first open.
      final TextField nameField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
      );
      expect(nameField.focusNode?.hasFocus ?? false, isFalse);

      await _enterKey(tester, 'add-relative-name-field', 'نور');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      await _tapKey(tester, 'add-person-sex-unknown');
      final FilledButton saveButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('add-relative-save')),
      );
      expect(saveButton.onPressed, isNotNull);
      await _tapKey(tester, 'add-relative-save');

      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(1));
      expect(handle.latest.people.single.id, PersonId('p1'));
      expect(handle.latest.people.single.displayName, 'نور');
      expect(handle.latest.people.single.sex, isNull);
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'first person batch adds father, mother, explicit current union and child in one save',
    (WidgetTester tester) async {
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('batch'),
        name: 'عائلة الاختبار',
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: empty,
        subjectId: null,
      );
      await _enterKey(tester, 'add-relative-name-field', 'أحمد');
      await _tapKey(tester, 'add-person-sex-male');
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-toggle')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsNothing,
      );
      await _tapKey(tester, 'add-person-relatives-toggle');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-father');
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsOneWidget,
      );
      // Row focused after adding.
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-person-row-name-1')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      await _enterKey(tester, 'add-person-row-name-1', 'محمد');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-mother');
      await _enterKey(tester, 'add-person-row-name-2', 'نورة');
      // Parents union option appears only with both parents and is explicit.
      expect(
        find.byKey(const ValueKey<String>('add-person-link-parents-spouse')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-summary-union')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-person-link-parents-spouse');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-son');
      await _enterKey(tester, 'add-person-row-name-3', 'فهد');
      // Parent kinds already used are disabled.
      await _tapKey(tester, 'add-person-add-relative');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-row-kind-father')),
            )
            .onSelected,
        isNull,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-row-kind-mother')),
            )
            .onSelected,
        isNull,
      );
      // Close the row-kind sheet without choosing anything.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      final FamilyTree tree = handle.latest;
      expect(tree.people, hasLength(4));
      expect(tree.people.map((Person p) => p.id).toSet(), <PersonId>{
        PersonId('p1'),
        PersonId('p2'),
        PersonId('p3'),
        PersonId('p4'),
      });
      expect(tree.unions, hasLength(1));
      expect(tree.unions.single.isCurrent, isTrue);
      expect(
        tree.parentLinksOfChild(PersonId('p1')).map((l) => l.parentId).toSet(),
        <PersonId>{PersonId('p2'), PersonId('p3')},
      );
      expect(
        tree.parentLinksOfChild(PersonId('p4')).single.parentId,
        PersonId('p1'),
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'later flow chooses relation before identity, locks sex, exposes all 21 kinds, and rejects neutral sex until chosen',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'later',
        people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-title')),
            )
            .data,
        'أضف قريبًا لـ أحمد',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-subject-id')),
            )
            .data,
        'المعرّف: p1',
      );
      // All 21 N21 kinds are reachable from the other-relationship picker.
      await _tapKey(tester, 'add-relation-other');
      for (final AddRelativeKind kind in AddRelativeKind.values) {
        expect(
          find.byKey(ValueKey<String>('add-relative-kind-${kind.name}')),
          findsOneWidget,
          reason: kind.name,
        );
      }
      final Finder neutralOption = find.byKey(
        const ValueKey<String>('add-relative-kind-siblingUnspecified'),
      );
      await tester.ensureVisible(neutralOption);
      await tester.pumpAndSettle();
      await tester.tap(neutralOption);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('add-relation-selected')),
        findsOneWidget,
      );

      // Direct daughter locks female sex.
      await _tapKey(tester, 'add-direct-kind-daughter');
      final ChoiceChip female = tester.widget<ChoiceChip>(
        find.byKey(const ValueKey<String>('add-person-sex-female')),
      );
      expect(female.selected, isTrue);
      expect(female.onSelected, isNull);
      expect(
        find.byKey(const ValueKey<String>('add-person-sex-locked-note')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-person-sex-male')),
            )
            .onSelected,
        isNull,
      );
      // Changing relation updates the locked sex visibly.
      await _tapKey(tester, 'add-direct-kind-son');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-person-sex-male')),
            )
            .selected,
        isTrue,
      );

      // Neutral sibling type needs an explicit tri-state choice.
      await _tapKey(tester, 'add-relation-other');
      final Finder neutralAgain = find.byKey(
        const ValueKey<String>('add-relative-kind-siblingUnspecified'),
      );
      await tester.ensureVisible(neutralAgain);
      await tester.pumpAndSettle();
      await tester.tap(neutralAgain);
      await tester.pumpAndSettle();
      await _enterKey(tester, 'add-relative-name-field', 'نور');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-person-sex-male')),
            )
            .onSelected,
        isNotNull,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      await _tapKey(tester, 'add-person-sex-unknown');
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people.last.sex, isNull);
      expect(handle.latest.claims, hasLength(2));
      final PersonId neutralId = handle.latest.people.last.id;
      expect(
        handle.latest.claims
            .where(
              (RelationClaim claim) =>
                  claim.subjectId == PersonId('p1') &&
                  claim.relativeId == neutralId,
            )
            .single
            .relation,
        ClaimRelation.siblingUnspecified,
      );
      expect(
        handle.latest.claims
            .where(
              (RelationClaim claim) =>
                  claim.subjectId == neutralId &&
                  claim.relativeId == PersonId('p1'),
            )
            .single
            .relation,
        ClaimRelation.brotherUnspecified,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'existing target uses full-screen picker, hides relatives, and saves by exact id',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'picker',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p3', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _selectOtherKind(tester, AddRelativeKind.siblingUnspecified);
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-section')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-target-existing');
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-section')),
        findsNothing,
      );
      await _tapKey(tester, 'add-relative-existing-search-field');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p1')),
        findsNothing,
      );
      await _enterKey(tester, 'existing-picker-search', 'p2');
      expect(
        find.byKey(const ValueKey<String>('existing-picker-option-p2')),
        findsOneWidget,
      );
      await _tapKey(tester, 'existing-picker-option-p2');
      expect(
        find.byKey(const ValueKey<String>('existing-person-picker')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-existing-selected')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-name-field')),
        findsNothing,
      );
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      expect(handle.latest.people, hasLength(3));
      expect(handle.latest.claims, hasLength(2));
      expect(
        handle.latest.claims
            .map((RelationClaim claim) => claim.relativeId)
            .toSet(),
        <PersonId>{PersonId('p2'), PersonId('p1')},
      );
      expect(
        handle.latest.claims.every(
          (RelationClaim claim) =>
              claim.relation == ClaimRelation.brotherUnspecified,
        ),
        isTrue,
      );
      // Later save resets the form, keeps relation, and announces success.
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-problems')),
        findsNothing,
      );
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      // Clean close after save does not prompt.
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
    },
  );

  testWidgets(
    'relatives section keeps row text on delete, contextual labels, errors badge and hides when existing',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'rows',
        people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      await _enterKey(tester, 'add-relative-name-field', 'فهد');
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-section')),
        findsOneWidget,
      );
      // Collapsed by default, no proactive empty rows.
      expect(
        find.byKey(const ValueKey<String>('add-person-row-1')),
        findsNothing,
      );
      await _tapKey(tester, 'add-person-relatives-toggle');
      // Center is male, so the locked father row is shown and parent rows are
      // hidden from the relatives picker for a child relation.
      expect(
        find.byKey(const ValueKey<String>('add-person-center-parent-locked')),
        findsOneWidget,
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
      // Empty added row blocks save and shows its own error.
      expect(
        find.byKey(const ValueKey<String>('add-person-row-error-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-error-badge')),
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
      await _enterKey(tester, 'add-person-row-name-1', 'سامر');
      // Sibling type defaults to unspecified and can be changed.
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>(
                  'add-person-row-sibling-kind-1-unspecified',
                ),
              ),
            )
            .selected,
        isTrue,
      );
      await _tapKey(tester, 'add-person-row-sibling-kind-1-full');
      await _tapKey(tester, 'add-person-add-relative');
      await _tapKey(tester, 'add-row-kind-sister');
      await _enterKey(tester, 'add-person-row-name-2', 'هند');
      // Delete the sister row; brother text and kind remain stable.
      final Finder deleteSister = find.byKey(
        const ValueKey<String>('add-person-row-delete-2'),
      );
      expect(tester.widget<IconButton>(deleteSister).tooltip, contains('هند'));
      await _tapKey(tester, 'add-person-row-delete-2');
      expect(
        find.byKey(const ValueKey<String>('add-person-row-name-2')),
        findsNothing,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-person-row-name-1')),
            )
            .controller!
            .text,
        'سامر',
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey<String>('add-person-row-sibling-kind-1-full'),
              ),
            )
            .selected,
        isTrue,
      );
      // Full brother with missing parents becomes an explicit claim and saves.
      await _tapKey(tester, 'add-relative-save');
      expect(handle.changes, 1);
      final PersonId childId = handle.latest.people[1].id;
      final PersonId brotherId = handle.latest.people[2].id;
      expect(handle.latest.parentLinksOfChild(childId).length, 1);
      expect(handle.latest.parentLinksOfChild(brotherId).length, 1);
      expect(
        handle.latest.parentLinksOfChild(brotherId).single.role,
        ParentRole.father,
      );
      expect(handle.latest.claims, hasLength(2));
      expect(
        handle.latest.claims.every(
          (RelationClaim claim) => claim.relation == ClaimRelation.fullBrother,
        ),
        isTrue,
      );
      // After save section is collapsed and clean; select target existing hides it.
      await _tapKey(tester, 'add-target-existing');
      expect(
        find.byKey(const ValueKey<String>('add-person-relatives-section')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'dirty close asks, keep editing preserves input, discard closes without change, rejection keeps draft',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'dirty',
        people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
      );
      final _HostHandle handle = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      // Clean immediate close.
      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(handle.changes, 0);

      final _HostHandle dirty = await _openSheet(
        tester,
        tree: tree,
        subjectId: PersonId('p1'),
      );
      await _tapKey(tester, 'add-direct-kind-son');
      await _enterKey(tester, 'add-relative-name-field', 'فهد');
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
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-relative-name-field')),
            )
            .controller!
            .text,
        'فهد',
      );

      // Stale tree rejection keeps sheet, draft and shows specific problem.
      dirty.latest = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: const <Person>[],
      );
      await _tapKey(tester, 'add-relative-save');
      expect(
        find.byKey(const ValueKey<String>('add-relative-problems')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-relative-name-field')),
            )
            .controller!
            .text,
        'فهد',
      );
      expect(dirty.changes, 0);

      await _tapKey(tester, 'add-relative-close');
      await _tapKey(tester, 'add-person-discard');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(dirty.changes, 0);
      expect(tree.people, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sheet fits 320x640 at 200 percent in both languages, themes and RTL/LTR with keyboard inset',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree tree = testTree(
        id: 'a11y',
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
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'add-direct-kind-son');
          // Other-parent section is available before the child name field.
          await _tapKey(tester, 'add-other-parent-new');
          await _enterKey(
            tester,
            'add-other-parent-new-name',
            'أم طويلة الاسم Mixed Latin 123',
          );
          // The long mixed name at 200% makes this tile taller than the
          // scroll viewport; scroll it in and tap a visible point near its top.
          final Finder unionTile = find.byKey(
            const ValueKey<String>('add-other-parent-record-union'),
          );
          await tester.ensureVisible(unionTile);
          await tester.pumpAndSettle();
          final Rect unionRect = tester.getRect(unionTile);
          await tester.tapAt(Offset(unionRect.center.dx, unionRect.top + 24));
          await tester.pumpAndSettle();
          expect(tester.widget<CheckboxListTile>(unionTile).value, isTrue);
          expect(tester.takeException(), isNull);
          await _enterKey(
            tester,
            'add-relative-name-field',
            'اسم طويل جدًا لاختبار الالتفاف والإتاحة 123',
          );
          expect(tester.takeException(), isNull);
          await _tapKey(tester, 'add-person-relatives-toggle');
          await _tapKey(tester, 'add-person-add-relative');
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
          // 48dp delete targets and semantic expanded state.
          final Size deleteSize = tester.getSize(
            find.byKey(const ValueKey<String>('add-person-row-delete-1')),
          );
          expect(deleteSize.width, greaterThanOrEqualTo(48));
          expect(deleteSize.height, greaterThanOrEqualTo(48));
          final Semantics toggle = tester.widget<Semantics>(
            find.byKey(
              const ValueKey<String>('add-person-relatives-toggle-semantics'),
            ),
          );
          expect(toggle.properties.expanded, isTrue);
          // Save button remains reachable above the simulated keyboard.
          await tester.ensureVisible(
            find.byKey(const ValueKey<String>('add-relative-save')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // Discard closes for the next loop iteration.
          await _tapKey(tester, 'add-relative-close');
          await _tapKey(tester, 'add-person-discard');
          expect(
            find.byKey(const ValueKey<String>('add-relative-sheet')),
            findsNothing,
          );
        }
      }
    },
  );
}
