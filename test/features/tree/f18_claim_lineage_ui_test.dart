import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/people/view/people_screen.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/f18_claim_lineage_oracle.dart';
import '../../support/kinship_builders.dart';

FamilyTree _ownerTree() => testTree(
  id: 'f18-ui',
  people: <Person>[
    for (final MapEntry<String, String> entry in f18OwnerNames.entries)
      testPerson(
        entry.key,
        sex: entry.key == 'mom' ? PersonSex.female : PersonSex.male,
        name: entry.value,
      ),
  ],
  parentLinks: <ParentLink>[
    motherLink('mom', 'me'),
    fatherLink('mgf', 'mom'),
    fatherLink('uncle', 'son'),
  ],
  claims: <RelationClaim>[
    testClaim(
      'claim-1',
      subjectId: 'mgf',
      relativeId: 'uncle',
      relation: ClaimRelation.brotherUnspecified,
    ),
  ],
);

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

TreeScreen _explainableTree(FamilyTree tree, {TreeController? controller}) {
  return TreeScreen(
    tree: tree,
    initialCenterId: PersonId('son'),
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
    'F18 owner son->me shows ابن ابنة عمي on card, picker, panel notice and people list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final SemanticsHandle semantics = tester.ensureSemantics();
      final FamilyTree tree = _ownerTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('son'),
      );
      addTearDown(controller.dispose);
      final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
      await tester.pumpWidget(
        _wrap(_explainableTree(tree, controller: controller)),
      );
      await tester.pumpAndSettle();

      final Text relation = tester.widget<Text>(
        _relationFinder(layout, PersonId('me')),
      );
      expect(relation.data, 'ابن ابنة عمي');
      expect(relation.maxLines, 2);
      expect(relation.overflow, TextOverflow.ellipsis);
      expect(find.byTooltip('ابن ابنة عمي'), findsOneWidget);
      final card = find.byKey(
        ValueKey<String>(
          'tree-card-${layout.registry.primaryOccurrenceOf(PersonId('me'))!.occurrenceId.value}',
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
                    (widget.properties.label?.contains('ابن ابنة عمي') ?? false),
              ),
            )
            .first,
      );
      expect(cardSemantics.label, contains('أنا'));
      expect(cardSemantics.label, contains('ابن ابنة عمي'));
      expect(
        cardSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );

      await _openExplainPicker(tester);
      final Finder targetRow = find.byKey(
        const ValueKey<String>('tree-explain-target-me'),
      );
      expect(targetRow, findsOneWidget);
      expect(
        find.descendant(of: targetRow, matching: find.text('ابن ابنة عمي')),
        findsOneWidget,
      );
      await tester.ensureVisible(targetRow);
      await tester.pumpAndSettle();
      await tester.tap(targetRow);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('son'));
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'relation-explanation-meaning-paternal_distant_cousin_male',
                ),
              ),
            )
            .data,
        'ابن ابنة عمي',
      );
      final String sentence = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-0'),
            ),
          )
          .data!;
      expect(sentence, f18SonToMeExplanationArabic);
      expect(sentence, isNot(contains('claim-1')));
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-claim-notice'),
              ),
            )
            .data,
        ar.relationClaimDerivedNotice,
      );
      expect(
        ar.relationClaimDerivedNotice,
        f18ClaimDerivedNoticeArabic,
      );
      expect(
        tester.getSemantics(
          find.byKey(
            const ValueKey<String>('relation-explanation-claim-notice'),
          ),
        ).label,
        contains(ar.relationClaimDerivedNotice),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();

      final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
        tree,
        PerspectiveRequest(
          treeId: tree.id,
          restoreGeneration: 0,
          dataRevision: 0,
          centerId: PersonId('son'),
          requestSequence: 1,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          PeopleScreen(
            tree: tree,
            centerId: PersonId('son'),
            snapshot: snapshot,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Text peopleRelation = tester.widget<Text>(
        find.byKey(const ValueKey<String>('person-row-relation-me')),
      );
      expect(peopleRelation.data, ar.peopleKinshipLabel('ابن ابنة عمي'));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'F18 panel shows the claim-derived notice and keeps baseline declaration-only rows without it',
    (WidgetTester tester) async {
      final FamilyTree tree = _ownerTree();
      final KinshipResolution derived = KinshipEngine(tree).resolve(
        centerId: PersonId('son'),
        targetId: PersonId('me'),
      );
      final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
      await tester.pumpWidget(
        _wrap(
          RelationshipExplanationPanel(
            data: RelationExplanationViewData(
              tree: tree,
              centerId: PersonId('son'),
              targetId: PersonId('me'),
              resolution: derived,
              selectedExplanationIndex: 0,
              onSelectExplanation: (int index) {},
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-claim-notice'),
              ),
            )
            .data,
        f18ClaimDerivedNoticeArabic,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        f18SonToMeExplanationArabic,
      );
      expect(
        tester.getSemantics(
          find.byKey(
            const ValueKey<String>('relation-explanation-claim-notice'),
          ),
        ).label,
        contains(f18ClaimDerivedNoticeArabic),
      );
      expect(tester.takeException(), isNull);
      expect(ar.relationClaimDerivedNotice, f18ClaimDerivedNoticeArabic);

      final KinshipResolution declaredOnly = KinshipEngine(tree).resolve(
        centerId: PersonId('mgf'),
        targetId: PersonId('uncle'),
      );
      await tester.pumpWidget(
        _wrap(
          RelationshipExplanationPanel(
            data: RelationExplanationViewData(
              tree: tree,
              centerId: PersonId('mgf'),
              targetId: PersonId('uncle'),
              resolution: declaredOnly,
              selectedExplanationIndex: 0,
              onSelectExplanation: (int index) {},
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('relation-explanation-claim-notice'),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'F18 composed label and notice stay readable at 320x640 and 200 percent in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FamilyTree tree = _ownerTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      for (final Locale locale in <Locale>[
        const Locale('ar'),
        const Locale('en'),
      ]) {
        final bool isArabic = locale.languageCode == 'ar';
        final String expectedLabel = isArabic
            ? 'ابن ابنة عمي'
            : 'son of daughter of my paternal uncle';
        final String expectedSentence = isArabic
            ? f18SonToMeExplanationArabic
            : f18SonToMeExplanationEnglish;
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              _explainableTree(tree),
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
            _relationFinder(layout, PersonId('me')),
          );
          expect(relation.data, expectedLabel);
          expect(relation.maxLines, 2);
          expect(relation.overflow, TextOverflow.ellipsis);
          expect(find.byTooltip(expectedLabel), findsOneWidget);
          final RenderParagraph paragraph = tester
              .renderObject<RenderParagraph>(
                _relationFinder(layout, PersonId('me')),
              );
          expect(paragraph.size.height, lessThanOrEqualTo(32.01));

          await _selectExplainTarget(tester, PersonId('me'));
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>(
                      'relation-explanation-sentence-0',
                    ),
                  ),
                )
                .data,
            expectedSentence,
          );
          final Finder notice = find.byKey(
            const ValueKey<String>('relation-explanation-claim-notice'),
          );
          expect(notice, findsOneWidget);
          expect(
            tester.widget<Text>(notice).data,
            isArabic
                ? f18ClaimDerivedNoticeArabic
                : f18ClaimDerivedNoticeEnglish,
          );
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const ValueKey<String>('relation-explanation-close')),
          );
          await tester.pumpAndSettle();
        }
      }
    },
  );
}
