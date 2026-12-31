import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/people/view/people_screen.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/f15_mixed_collateral_oracle.dart';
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
    home: Scaffold(body: SafeArea(child: child)),
  );
}

class _BuiltOracleTree {
  const _BuiltOracleTree(this.tree, this.targetId);

  final FamilyTree tree;
  final PersonId targetId;
}

_BuiltOracleTree _buildOracleTree(
  String id, {
  Map<String, String> names = const <String, String>{},
}) {
  final F15MixedCollateralOracleCase oracle = f15MixedCollateralOracle
      .firstWhere((F15MixedCollateralOracleCase item) => item.id == id);
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male, name: names['c'] ?? 'أنا'),
  ];
  final List<ParentLink> links = <ParentLink>[];
  String currentId = 'c';
  for (int index = 0; index < oracle.ascentRoles.length; index++) {
    final ParentRole role = oracle.ascentRoles[index];
    final String parentId = 'p${index + 1}';
    people.add(
      testPerson(
        parentId,
        sex: role == ParentRole.father ? PersonSex.male : PersonSex.female,
        name: names[parentId] ?? parentId,
      ),
    );
    links.add(testLink(parentId: parentId, childId: currentId, role: role));
    currentId = parentId;
  }
  for (int index = 0; index < oracle.descentSexes.length; index++) {
    final PersonSex? sex = oracle.descentSexes[index];
    final String childId = 'd${index + 1}';
    people.add(testPerson(childId, sex: sex, name: names[childId] ?? childId));
    final ParentRole role = switch (people
        .firstWhere((Person person) => person.id == PersonId(currentId))
        .sex) {
      PersonSex.male => ParentRole.father,
      PersonSex.female => ParentRole.mother,
      null => ParentRole.father,
    };
    links.add(testLink(parentId: currentId, childId: childId, role: role));
    currentId = childId;
  }
  final FamilyTree tree = testTree(
    id: 'ui-$id',
    people: people,
    parentLinks: links,
  );
  return _BuiltOracleTree(tree, PersonId('d${oracle.descentSexes.length}'));
}

TreeScreen _explainableTree(FamilyTree tree, {TreeController? controller}) {
  return TreeScreen(
    tree: tree,
    initialCenterId: PersonId('c'),
    controller: controller,
    explanationPanelBuilder: (
      BuildContext context,
      RelationExplanationViewData data,
    ) => RelationshipExplanationPanel(data: data),
  );
}

Finder _relationFinder(TreeLayout layout, PersonId personId) {
  final node = layout.registry.primaryOccurrenceOf(personId)!;
  return find.byKey(
    ValueKey<String>('tree-card-relation-${node.occurrenceId.value}'),
  );
}

Future<void> _openExplainPicker(WidgetTester tester) async {
  final Finder button = find.byKey(const ValueKey<String>('tree-explain'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _selectExplainTarget(
  WidgetTester tester,
  PersonId targetId,
) async {
  await _openExplainPicker(tester);
  final Finder row = find.byKey(
    ValueKey<String>('tree-explain-target-${targetId.value}'),
  );
  await tester.scrollUntilVisible(
    row,
    120,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey<String>('tree-explain-targets')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'F15 owner sample shows خالة أبي on the card, picker, panel and people list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final SemanticsHandle semantics = tester.ensureSemantics();
      final _BuiltOracleTree built = _buildOracleTree(
        'owner-sample',
        names: const <String, String>{
          'c': 'أنا',
          'p1': 'أبي',
          'p2': 'جدتي',
          'p3': 'أبو الجدة',
          'd1': 'سعاد',
        },
      );
      final TreeLayout layout = TreeLayout.compute(built.tree);
      final TreeController controller = TreeController(
        tree: built.tree,
        initialCenterId: PersonId('c'),
      );
      addTearDown(controller.dispose);
      final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
      await tester.pumpWidget(
        _wrap(_explainableTree(built.tree, controller: controller)),
      );
      await tester.pumpAndSettle();

      final Text relation = tester.widget<Text>(
        _relationFinder(layout, built.targetId),
      );
      expect(relation.data, 'خالة أبي');
      expect(relation.maxLines, 2);
      expect(relation.overflow, TextOverflow.ellipsis);
      expect(find.byTooltip('خالة أبي'), findsOneWidget);
      final card = find.byKey(
        ValueKey<String>(
          'tree-card-${layout.registry.primaryOccurrenceOf(built.targetId)!.occurrenceId.value}',
        ),
      );
      final SemanticsNode cardSemantics = tester.getSemantics(
        find
            .descendant(
              of: card,
              matching: find.byWidgetPredicate(
                (Widget widget) =>
                    widget is Semantics &&
                    widget.properties.button == true &&
                    (widget.properties.label?.contains('خالة أبي') ?? false),
              ),
            )
            .first,
      );
      expect(cardSemantics.label, contains('سعاد'));
      expect(cardSemantics.label, contains('خالة أبي'));
      expect(
        cardSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );

      await _openExplainPicker(tester);
      final Finder targetRow = find.byKey(
        const ValueKey<String>('tree-explain-target-d1'),
      );
      expect(targetRow, findsOneWidget);
      expect(
        find.descendant(of: targetRow, matching: find.text('خالة أبي')),
        findsOneWidget,
      );
      await tester.ensureVisible(targetRow);
      await tester.pumpAndSettle();
      await tester.tap(targetRow);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('c'));
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'relation-explanation-meaning-paternal_great_aunt',
                ),
              ),
            )
            .data,
        'خالة أبي',
      );
      final String sentence = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-0'),
            ),
          )
          .data!;
      expect(sentence, endsWith('إذن سعاد خالة أبي.'));
      expect(sentence, isNot(contains('أحد أسلافي')));
      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();

      final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
        built.tree,
        PerspectiveRequest(
          treeId: built.tree.id,
          restoreGeneration: 0,
          dataRevision: 0,
          centerId: PersonId('c'),
          requestSequence: 1,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          PeopleScreen(
            tree: built.tree,
            centerId: PersonId('c'),
            snapshot: snapshot,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Text peopleRelation = tester.widget<Text>(
        find.byKey(const ValueKey<String>('person-row-relation-d1')),
      );
      expect(peopleRelation.data, ar.peopleKinshipLabel('خالة أبي'));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'F15 owner sample and a long distributed label stay readable at 320x640 and 200 percent in both languages and directions',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final _BuiltOracleTree owner = _buildOracleTree(
        'owner-sample',
        names: const <String, String>{
          'c': 'أنا',
          'p1': 'أبي',
          'p2': 'جدتي',
          'p3': 'أبو الجدة',
          'd1': 'سعاد',
        },
      );
      final _BuiltOracleTree long = _buildOracleTree(
        'distant-unknown-branch-and-target',
      );
      final TreeLayout ownerLayout = TreeLayout.compute(owner.tree);
      final TreeLayout longLayout = TreeLayout.compute(long.tree);
      // T05 open-fit would zoom this synthetic tree to an overview level at
      // 320x640/200%; keep standard zoom here so the composed-relation
      // two-line layout and overflow checks stay measured at standard zoom.
      final TreeController ownerController = TreeController(
        tree: owner.tree,
        initialCenterId: PersonId('c'),
        initialZoom: 1.0,
      );
      final TreeController longController = TreeController(
        tree: long.tree,
        initialCenterId: PersonId('c'),
        initialZoom: 1.0,
      );
      addTearDown(ownerController.dispose);
      addTearDown(longController.dispose);
      for (final Locale locale in <Locale>[
        const Locale('ar'),
        const Locale('en'),
      ]) {
        final bool isArabic = locale.languageCode == 'ar';
        final String ownerLabel = isArabic
            ? 'خالة أبي'
            : 'maternal aunt of my father';
        final String longLabel = isArabic
            ? 'ابن خال أبي أو ابنة خال أبي أو ابن خالة أبي أو ابنة خالة أبي'
            : 'son of maternal uncle of my father or daughter of maternal uncle of my father or son of maternal aunt of my father or daughter of maternal aunt of my father';
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              _explainableTree(owner.tree, controller: ownerController),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(tester.element(find.byType(TreeScreen))),
            isArabic ? TextDirection.rtl : TextDirection.ltr,
          );
          final Text relation = tester.widget<Text>(
            _relationFinder(ownerLayout, owner.targetId),
          );
          expect(relation.data, ownerLabel);
          expect(relation.maxLines, 2);
          expect(relation.overflow, TextOverflow.ellipsis);
          expect(find.byTooltip(ownerLabel), findsOneWidget);
          final RenderParagraph paragraph = tester
              .renderObject<RenderParagraph>(
                _relationFinder(ownerLayout, owner.targetId),
              );
          expect(paragraph.size.height, lessThanOrEqualTo(32.01));
          final List<TextBox> boxes = paragraph.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: paragraph.text.toPlainText().length,
            ),
          );
          expect(boxes, isNotEmpty);
          for (final TextBox box in boxes) {
            expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 0.01));
          }

          await _selectExplainTarget(tester, owner.targetId);
          expect(
            find.byKey(const ValueKey<String>('relation-explanation-panel')),
            findsOneWidget,
          );
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>(
                      'relation-explanation-meaning-paternal_great_aunt',
                    ),
                  ),
                )
                .data,
            ownerLabel,
          );
          final String sentence = tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('relation-explanation-sentence-0'),
                ),
              )
              .data!;
          expect(sentence, contains(ownerLabel));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrap(
              _explainableTree(long.tree, controller: longController),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final Text longRelation = tester.widget<Text>(
            _relationFinder(longLayout, long.targetId),
          );
          expect(longRelation.data, longLabel);
          expect(longRelation.maxLines, 2);
          expect(longRelation.overflow, TextOverflow.ellipsis);
          final RenderParagraph longParagraph = tester
              .renderObject<RenderParagraph>(
                _relationFinder(longLayout, long.targetId),
              );
          expect(longParagraph.size.height, lessThanOrEqualTo(32.01));
          expect(find.byTooltip(longLabel), findsOneWidget);
          final SemanticsNode longSemantics = tester.getSemantics(
            find
                .descendant(
                  of: find.byKey(
                    ValueKey<String>(
                      'tree-card-${longLayout.registry.primaryOccurrenceOf(long.targetId)!.occurrenceId.value}',
                    ),
                  ),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(longSemantics.label, contains(longLabel));
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
